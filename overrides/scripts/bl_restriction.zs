// scripts/bl_restriction.zs
// Blocks non-Betweenlands items when entering dimension -50
// until the player has the NBT tag "bl_unlocked" set to true.

import crafttweaker.event.EntityTravelToDimensionEvent;
import crafttweaker.event.EntityLivingEquipmentChangeEvent;
import crafttweaker.player.IPlayer;
import crafttweaker.item.IItemStack;
import crafttweaker.entity.IEntityEquipmentSlot;

static betweenlandsID as int = -50;
static scriptDebug as bool = false;

// Check if the player is unlocked (has the NBT tag)
function isUnlocked(player as IPlayer) as bool {
    return player.data.getBoolean("bl_unlocked");
}

// Returns true if the item is NOT allowed in The Betweenlands
function isRestricted(stack as IItemStack) as bool {
    if (isNull(stack)) return false;
    // Allow all Betweenlands items
    if (stack.definition.owner == "thebetweenlands") return false;
    // Allow essential survival items (edit this list as needed)
    if (stack.definition.id == "minecraft:water_bucket") return false;
    if (stack.definition.id == "minecraft:cooked_beef") return false;
    if (stack.definition.id == "minecraft:cooked_porkchop") return false;
    if (stack.definition.id == "minecraft:bread") return false;
    // Everything else is restricted
    return true;
}

// Drop an item at the player's feet
function dropAtPlayer(stack as IItemStack, player as IPlayer) as void {
    val itemEntity = stack.createEntityItem(player.world, player.position);
    itemEntity.posX = player.posX;
    itemEntity.posY = player.posY + 3.0;
    itemEntity.posZ = player.posZ;
    itemEntity.motionY = 0.3;
    player.world.spawnEntity(itemEntity);
}

// === MAIN: Player travelling TO The Betweenlands ===
events.onEntityTravelToDimension(function(event as EntityTravelToDimensionEvent) {
    if (event.entity.world.remote) return;
    if (event.dimension != betweenlandsID) return;
    if (!(event.entity instanceof IPlayer)) return;

    val player as IPlayer = event.entity;

    // If unlocked, allow everything
    if (isUnlocked(player)) {
        if (scriptDebug)
            print(player.name + " is UNLOCKED - items allowed");
        return;
    }

    // --- LOCKED: strip non-BL items ---
    if (scriptDebug)
        print(player.name + " is LOCKED - stripping items");

    // 1) Equipment slots (mainhand, offhand, armor)
    for (slot in player.equipmentSlots) {
        val equip = player.getEquipmentStack(slot);
        if (isRestricted(equip)) {
            dropAtPlayer(equip, player);
            player.setItemToSlot(slot, null);
        }
    }

    // 2) Main inventory (slots 0-35) + offhand (slot 40)
    for (i in 0..40) {
        val stack = player.getInventoryStack(i);
        if (isRestricted(stack)) {
            dropAtPlayer(stack, player);
            player.setInventorySlotItem(i, null);
        }
    }

    // 3) Notify
    player.sendChat("§c[The Betweenlands] You may not bring Overworld items until you complete all quests!");
    player.sendChat("§7Your items were left at the portal.");
});

// === SAFETY: Block equipping restricted items while IN BL ===
events.onEntityLivingEquipmentChange(function(event as EntityLivingEquipmentChangeEvent) {
    if (event.entityLivingBase.world.remote) return;
    if (event.entityLivingBase.dimension != betweenlandsID) return;
    if (!(event.entityLivingBase instanceof IPlayer)) return;
    if (isNull(event.newItem)) return;

    val player as IPlayer = event.entityLivingBase;
    if (isUnlocked(player)) return;

    if (isRestricted(event.newItem)) {
        player.sendChat("§c[The Betweenlands] Item removed: " + event.newItem.definition.id);
        dropAtPlayer(event.newItem, player);
    }
});

print("--- BL Restriction loaded. Uses NBT tag 'bl_unlocked'. ---");   
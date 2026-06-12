using { /Fortnite.com/Devices }
using { /Verse.org/Simulation }
using { /Verse.org/Colors }
using { /UnrealEngine.com/Temporary/UI }
using { /Fortnite.com/Marketplace }
using { /Verse.org/Assets }
using { /Verse.org }
using { /Verse.org/Native }
using { /Verse.org/SceneGraph }
using { /Fortnite.com/AI}
using { /Fortnite.com/Characters}
using { /Verse.org/SpatialMath}
using { /Verse.org/Random}

# Editor configuration for one durable Marketplace item and the physical item it grants.
items_to_purchase<public> := class<concrete>:
    # REQUIRED: assign a different ItemSlot for every separately purchased product.
    # If two entries use the same slot, purchasing either entry makes both entries owned.
    @editable
    EntitlementSlot<public> : concrete_subtype(entitlement) = ItemSlot1

    # Keep this enabled for permanent inventory products. Disable only when the entitlement unlocks
    # some other persistent system and should not re-grant this physical item when the player joins.
    @editable
    RestoreItemOnJoin<public> : logic = true

    @editable
    IncludeForSale<public> : logic = false

    @editable
    Name<public> : string = "Name"

    @editable
    Description<public> : string = "Description"

    @editable
    ShortDescription<public> : string = "Short Description"

    @editable
    Icon<public> : texture = blank

    @editable
    Price<public> : float = 50.0

    # This granter gives only this configured purchase's inventory item.
    @editable
    ItemGranter<public> : item_granter_device = item_granter_device{}

    # Optional additional purchase-only gameplay signal. This does not run during join restoration.
    @editable
    DoStuffTrigger<public> : ?trigger_device = false

    # Optional trigger that opens only this item's purchase dialog.
    @editable
    ShowOnlyThisTrigger<public> : ?trigger_device = false
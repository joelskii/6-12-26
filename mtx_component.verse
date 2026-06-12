using { /Fortnite.com/Marketplace }
using { /Verse.org/Assets }

# All sold inventory items are durable entitlements. Epic Marketplace persists durable ownership
# across sessions, allows only one purchase, and reports refunds/moderation through entitlement events.
my_island_entitlement<public> := class<abstract><castable>(entitlement){}

DefaultMessage<localizes> : message = "Default"
ItemSlotMessage1<localizes> : message = "Item1"
ItemSlotMessage2<localizes> : message = "Item2"
ItemSlotMessage3<localizes> : message = "Item3"
ItemSlotMessage4<localizes> : message = "Item4"
ItemSlotMessage5<localizes> : message = "Item5"
ItemSlotMessage6<localizes> : message = "Item6"
ItemSlotMessage7<localizes> : message = "Item7"
ItemSlotMessage8<localizes> : message = "Item8"
ItemSlotMessage9<localizes> : message = "Item9"
ItemSlotMessage10<localizes> : message = "Item10"
ItemSlotMessage11<localizes> : message = "Item11"
ItemSlotMessage12<localizes> : message = "Item12"
ItemSlotMessage13<localizes> : message = "Item13"
ItemSlotMessage14<localizes> : message = "Item14"
ItemSlotMessage15<localizes> : message = "Item15"
ItemSlotMessage16<localizes> : message = "Item16"
ItemSlotMessage17<localizes> : message = "Item17"
ItemSlotMessage18<localizes> : message = "Item18"
ItemSlotMessage19<localizes> : message = "Item19"
ItemSlotMessage20<localizes> : message = "Item20"

DynamicOffer<public> := class(entitlement_offer):
    var Name<override> : message = DefaultMessage
    var Description<override> : message = DefaultMessage
    var ShortDescription<override> : message = DefaultMessage
    var Icon<override> : texture = blank
    EntitlementType<override> : concrete_subtype(entitlement) = ItemSlot1
    Price<override> : price_dimension = MakePriceVBucks(50.0)

ItemSlot1<public> := class<concrete>(my_island_entitlement):
    var Name<override> : message = ItemSlotMessage1
    var Description<override> : message = ItemSlotMessage1
    var ShortDescription<override> : message = ItemSlotMessage1
    var Icon<override> : texture = blank
    MaxCount<override> : int = 1
    Consumable<override> : logic = false
    ConsequentialToGameplay<override> : logic = true

ItemSlot2<public> := class<concrete>(my_island_entitlement):
    var Name<override> : message = ItemSlotMessage2
    var Description<override> : message = ItemSlotMessage2
    var ShortDescription<override> : message = ItemSlotMessage2
    var Icon<override> : texture = blank
    MaxCount<override> : int = 1
    Consumable<override> : logic = false
    ConsequentialToGameplay<override> : logic = true

ItemSlot3<public> := class<concrete>(my_island_entitlement):
    var Name<override> : message = ItemSlotMessage3
    var Description<override> : message = ItemSlotMessage3
    var ShortDescription<override> : message = ItemSlotMessage3
    var Icon<override> : texture = blank
    MaxCount<override> : int = 1
    Consumable<override> : logic = false
    ConsequentialToGameplay<override> : logic = true

ItemSlot4<public> := class<concrete>(my_island_entitlement):
    var Name<override> : message = ItemSlotMessage4
    var Description<override> : message = ItemSlotMessage4
    var ShortDescription<override> : message = ItemSlotMessage4
    var Icon<override> : texture = blank
    MaxCount<override> : int = 1
    Consumable<override> : logic = false
    ConsequentialToGameplay<override> : logic = true

ItemSlot5<public> := class<concrete>(my_island_entitlement):
    var Name<override> : message = ItemSlotMessage5
    var Description<override> : message = ItemSlotMessage5
    var ShortDescription<override> : message = ItemSlotMessage5
    var Icon<override> : texture = blank
    MaxCount<override> : int = 1
    Consumable<override> : logic = false
    ConsequentialToGameplay<override> : logic = true

ItemSlot6<public> := class<concrete>(my_island_entitlement):
    var Name<override> : message = ItemSlotMessage6
    var Description<override> : message = ItemSlotMessage6
    var ShortDescription<override> : message = ItemSlotMessage6
    var Icon<override> : texture = blank
    MaxCount<override> : int = 1
    Consumable<override> : logic = false
    ConsequentialToGameplay<override> : logic = true

ItemSlot7<public> := class<concrete>(my_island_entitlement):
    var Name<override> : message = ItemSlotMessage7
    var Description<override> : message = ItemSlotMessage7
    var ShortDescription<override> : message = ItemSlotMessage7
    var Icon<override> : texture = blank
    MaxCount<override> : int = 1
    Consumable<override> : logic = false
    ConsequentialToGameplay<override> : logic = true

ItemSlot8<public> := class<concrete>(my_island_entitlement):
    var Name<override> : message = ItemSlotMessage8
    var Description<override> : message = ItemSlotMessage8
    var ShortDescription<override> : message = ItemSlotMessage8
    var Icon<override> : texture = blank
    MaxCount<override> : int = 1
    Consumable<override> : logic = false
    ConsequentialToGameplay<override> : logic = true

ItemSlot9<public> := class<concrete>(my_island_entitlement):
    var Name<override> : message = ItemSlotMessage9
    var Description<override> : message = ItemSlotMessage9
    var ShortDescription<override> : message = ItemSlotMessage9
    var Icon<override> : texture = blank
    MaxCount<override> : int = 1
    Consumable<override> : logic = false
    ConsequentialToGameplay<override> : logic = true

ItemSlot10<public> := class<concrete>(my_island_entitlement):
    var Name<override> : message = ItemSlotMessage10
    var Description<override> : message = ItemSlotMessage10
    var ShortDescription<override> : message = ItemSlotMessage10
    var Icon<override> : texture = blank
    MaxCount<override> : int = 1
    Consumable<override> : logic = false
    ConsequentialToGameplay<override> : logic = true

ItemSlot11<public> := class<concrete>(my_island_entitlement):
    var Name<override> : message = ItemSlotMessage11
    var Description<override> : message = ItemSlotMessage11
    var ShortDescription<override> : message = ItemSlotMessage11
    var Icon<override> : texture = blank
    MaxCount<override> : int = 1
    Consumable<override> : logic = false
    ConsequentialToGameplay<override> : logic = true

ItemSlot12<public> := class<concrete>(my_island_entitlement):
    var Name<override> : message = ItemSlotMessage12
    var Description<override> : message = ItemSlotMessage12
    var ShortDescription<override> : message = ItemSlotMessage12
    var Icon<override> : texture = blank
    MaxCount<override> : int = 1
    Consumable<override> : logic = false
    ConsequentialToGameplay<override> : logic = true

ItemSlot13<public> := class<concrete>(my_island_entitlement):
    var Name<override> : message = ItemSlotMessage13
    var Description<override> : message = ItemSlotMessage13
    var ShortDescription<override> : message = ItemSlotMessage13
    var Icon<override> : texture = blank
    MaxCount<override> : int = 1
    Consumable<override> : logic = false
    ConsequentialToGameplay<override> : logic = true

ItemSlot14<public> := class<concrete>(my_island_entitlement):
    var Name<override> : message = ItemSlotMessage14
    var Description<override> : message = ItemSlotMessage14
    var ShortDescription<override> : message = ItemSlotMessage14
    var Icon<override> : texture = blank
    MaxCount<override> : int = 1
    Consumable<override> : logic = false
    ConsequentialToGameplay<override> : logic = true

ItemSlot15<public> := class<concrete>(my_island_entitlement):
    var Name<override> : message = ItemSlotMessage15
    var Description<override> : message = ItemSlotMessage15
    var ShortDescription<override> : message = ItemSlotMessage15
    var Icon<override> : texture = blank
    MaxCount<override> : int = 1
    Consumable<override> : logic = false
    ConsequentialToGameplay<override> : logic = true

ItemSlot16<public> := class<concrete>(my_island_entitlement):
    var Name<override> : message = ItemSlotMessage16
    var Description<override> : message = ItemSlotMessage16
    var ShortDescription<override> : message = ItemSlotMessage16
    var Icon<override> : texture = blank
    MaxCount<override> : int = 1
    Consumable<override> : logic = false
    ConsequentialToGameplay<override> : logic = true

ItemSlot17<public> := class<concrete>(my_island_entitlement):
    var Name<override> : message = ItemSlotMessage17
    var Description<override> : message = ItemSlotMessage17
    var ShortDescription<override> : message = ItemSlotMessage17
    var Icon<override> : texture = blank
    MaxCount<override> : int = 1
    Consumable<override> : logic = false
    ConsequentialToGameplay<override> : logic = true

ItemSlot18<public> := class<concrete>(my_island_entitlement):
    var Name<override> : message = ItemSlotMessage18
    var Description<override> : message = ItemSlotMessage18
    var ShortDescription<override> : message = ItemSlotMessage18
    var Icon<override> : texture = blank
    MaxCount<override> : int = 1
    Consumable<override> : logic = false
    ConsequentialToGameplay<override> : logic = true

ItemSlot19<public> := class<concrete>(my_island_entitlement):
    var Name<override> : message = ItemSlotMessage19
    var Description<override> : message = ItemSlotMessage19
    var ShortDescription<override> : message = ItemSlotMessage19
    var Icon<override> : texture = blank
    MaxCount<override> : int = 1
    Consumable<override> : logic = false
    ConsequentialToGameplay<override> : logic = true

ItemSlot20<public> := class<concrete>(my_island_entitlement):
    var Name<override> : message = ItemSlotMessage20
    var Description<override> : message = ItemSlotMessage20
    var ShortDescription<override> : message = ItemSlotMessage20
    var Icon<override> : texture = blank
    MaxCount<override> : int = 1
    Consumable<override> : logic = false
    ConsequentialToGameplay<override> : logic = true
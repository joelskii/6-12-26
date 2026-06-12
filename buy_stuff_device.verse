using { /Fortnite.com/Devices }
using { /Fortnite.com/Marketplace }
using { /Fortnite.com/Playspaces }
using { /Fortnite.com/UI }
using { /UnrealEngine.com/Temporary/Diagnostics }
using { /UnrealEngine.com/Temporary/UI }
using { /Verse.org/Assets }
using { /Verse.org/Simulation }

StrToMessage<localizes>(Value : string) : message = "{Value}"

# Keeps an item index attached to an optional single-offer trigger subscription.
buy_single_offer_handler := class:
    Device : buy_stuff_device
    ItemIndex : int

    HandleTriggered(MaybeAgent : ?agent) : void =
        Device.HandleSingleOfferTriggered(MaybeAgent, ItemIndex)

# Keeps one configured item attached to its entitlement-change subscription.
item_purchase_subscriber := class:
    ItemData : items_to_purchase
    ItemIndex : int
    Device : buy_stuff_device

    OnChanged(Player : player, Changes : []entitlement_change(entitlement)) : void =
        Device.HandleEntitlementChanged(Player, ItemData, ItemIndex, Changes)

buy_stuff_device<public> := class(creative_device):
    @editable
    BuyTriggers : []trigger_device = array{}

    @editable
    BuyButtons : []button_device = array{}

    @editable
    ItemsToPurchase : []items_to_purchase = array{}

    @editable
    PurchaseAudio : audio_player_device = audio_player_device{}

    var OffersForSale : []offer = array{}
    var DeviceSubscriptions : []cancelable = array{}
    var PlayerSubscriptions : [player][]cancelable = map{}
    var SingleOfferHandlers : []buy_single_offer_handler = array{}

    # Prevents join validation and entitlement events from granting the same inventory item twice
    # during one session. Marketplace remains the permanent ownership source of truth.
    var GrantedItemFlags : [player][int]logic = map{}

    MakeOffer(Item : items_to_purchase) : DynamicOffer =
        return DynamicOffer{
            Name := StrToMessage(Item.Name)
            Description := StrToMessage(Item.Description)
            ShortDescription := StrToMessage(Item.ShortDescription)
            Icon := Item.Icon
            Price := MakePriceVBucks(Item.Price)
            EntitlementType<override> := Item.EntitlementSlot
        }

    MakeOffers() : void =
        set OffersForSale = array{}
        for (Item : ItemsToPurchase):
            if (Item.IncludeForSale = true):
                set OffersForSale += array{MakeOffer(Item)}

    TriggerBuy(MaybeAgent : ?agent) : void =
        if:
            Agent := MaybeAgent?
            Player := player[Agent]
            Player.IsActive[]
        then:
            spawn{ShowAllOffers(Player)}

    ButtonBuy(Agent : agent) : void =
        if:
            Player := player[Agent]
            Player.IsActive[]
        then:
            spawn{ShowAllOffers(Player)}

    ShowAllOffers(Player : player)<suspends> : void =
        if (Player.IsActive[]):
            ShowOffersDialog(Player, OffersForSale)

    HandleSingleOfferTriggered<public>(MaybeAgent : ?agent, ItemIndex : int) : void =
        if:
            Agent := MaybeAgent?
            Player := player[Agent]
            Player.IsActive[]
            Item := ItemsToPurchase[ItemIndex]
            Item.IncludeForSale = true
        then:
            spawn{BuySingleOffer(Player, Item)}

    BuySingleOffer(Player : player, Item : items_to_purchase)<suspends> : void =
        if (Player.IsActive[]):
            BuyOffer(Player, MakeOffer(Item))

    OnPlayerAdded(NewPlayer : player) : void =
        if (NewPlayer.IsActive[]):
            SubscribePlayerToShop(NewPlayer)
            spawn{RestoreOwnedItems(NewPlayer)}

    SubscribePlayerToShop(Player : player) : void =
        if:
            Player.IsActive[]
            not PlayerSubscriptions[Player]
        then:
            var NewSubscriptions : []cancelable = array{}
            # Subscribe every configured item, including items no longer for sale, so prior owners
            # still receive refund/moderation updates and can restore their inventory item.
            for (ItemIndex -> Item : ItemsToPurchase):
                Subscriber := item_purchase_subscriber{ItemData := Item, ItemIndex := ItemIndex, Device := Self}
                set NewSubscriptions += array{
                    GetEntitlementsChangedEvent(Player, Item.EntitlementSlot).Subscribe(Subscriber.OnChanged)
                }
            if (set PlayerSubscriptions[Player] = NewSubscriptions):
                Print("buy_stuff_device: subscribed player to {NewSubscriptions.Length} durable items")

    RestoreOwnedItems(Player : player)<suspends> : void =
        if (not Player.IsActive[]):
            return

        for (ItemIndex -> Item : ItemsToPurchase):
            if (Item.RestoreItemOnJoin = true):
                PurchasedEntitlements := GetPurchasedEntitlements(Player, Item.EntitlementSlot)
                if (not Player.IsActive[]):
                    return

                var OwnedQuantity : int = 0
                for (PurchasedEntitlement : PurchasedEntitlements):
                    set OwnedQuantity += PurchasedEntitlement(1)

                Print("buy_stuff_device: ownership check for item index {ItemIndex} ({Item.Name}) returned quantity {OwnedQuantity}")
                if (OwnedQuantity > 0):
                    GrantOwnedItem(Player, Item, ItemIndex)

    HandleEntitlementChanged<public>(Player : player, Item : items_to_purchase, ItemIndex : int, Changes : []entitlement_change(entitlement)) : void =
        if (not Player.IsActive[]):
            return

        for (Change : Changes):
            # Change > 0 means a purchase/restoration grant. Quantity can also change because of
            # refunds or moderation, so never grant when ownership was removed.
            Print("buy_stuff_device: entitlement change for item index {ItemIndex} ({Item.Name}): change {Change.Change}, quantity {Change.Quantity}")
            if (Change.Change > 0 and Change.Quantity > 0):
                WasNewlyGranted := GrantOwnedItem(Player, Item, ItemIndex)
                if (WasNewlyGranted?):
                    PurchaseAudio.Play(Player)
                    spawn{ShowPurchaseUI(Player)}
                    if (PurchaseTrigger := Item.DoStuffTrigger?):
                        PurchaseTrigger.Trigger(Player)

    ShowPurchaseUI(Player : player)<suspends> : void =
        if:
            Player.IsActive[]
            PlayerUI := GetPlayerUI[Player]
        then:
            PurchaseWidget := ui.RemotePopUp{}
            set PurchaseWidget.PurchaseAnim = 1.0
            PlayerUI.AddWidget(PurchaseWidget, player_ui_slot{InputMode := ui_input_mode.None})
            set PurchaseWidget.PurchaseAnim = 0.0
            Sleep(3.0)
            if (Player.IsActive[]):
                PlayerUI.RemoveWidget(PurchaseWidget)

    GrantOwnedItem(Player : player, Item : items_to_purchase, ItemIndex : int) : logic =
        if (not Player.IsActive[]):
            return false

        var PlayerFlags : [int]logic = map{}
        if (ExistingFlags := GrantedItemFlags[Player]):
            set PlayerFlags = ExistingFlags
        if (PlayerFlags[ItemIndex] = true):
            return false

        Item.ItemGranter.GrantItem(Player)
        if (set PlayerFlags[ItemIndex] = true):
            if (set GrantedItemFlags[Player] = PlayerFlags):
                Print("buy_stuff_device: granted owned item index {ItemIndex} to player")
                return true
        return false

    HandlePlayerRemoved(Player : player) : void =
        if (Subscriptions := PlayerSubscriptions[Player]):
            for (Subscription : Subscriptions):
                Subscription.Cancel()
        RemovePlayerSubscriptionEntry(Player)
        RemovePlayerGrantFlags(Player)

    RemovePlayerSubscriptionEntry(Player : player) : void =
        var RemainingSubscriptions : [player][]cancelable = map{}
        for (ExistingPlayer -> Subscriptions : PlayerSubscriptions, ExistingPlayer <> Player):
            if (set RemainingSubscriptions[ExistingPlayer] = Subscriptions) {}
        set PlayerSubscriptions = RemainingSubscriptions

    RemovePlayerGrantFlags(Player : player) : void =
        var RemainingFlags : [player][int]logic = map{}
        for (ExistingPlayer -> Flags : GrantedItemFlags, ExistingPlayer <> Player):
            if (set RemainingFlags[ExistingPlayer] = Flags) {}
        set GrantedItemFlags = RemainingFlags

    OnBegin<override>()<suspends> : void =
        MakeOffers()

        for (BuyTrigger : BuyTriggers):
            set DeviceSubscriptions += array{BuyTrigger.TriggeredEvent.Subscribe(TriggerBuy)}
        for (BuyButton : BuyButtons):
            set DeviceSubscriptions += array{BuyButton.InteractedWithEvent.Subscribe(ButtonBuy)}
        for (ItemIndex -> Item : ItemsToPurchase):
            if (SingleOfferTrigger := Item.ShowOnlyThisTrigger?):
                Handler := buy_single_offer_handler{Device := Self, ItemIndex := ItemIndex}
                set SingleOfferHandlers += array{Handler}
                set DeviceSubscriptions += array{SingleOfferTrigger.TriggeredEvent.Subscribe(Handler.HandleTriggered)}

        set DeviceSubscriptions += array{
            GetPlayspace().PlayerAddedEvent().Subscribe(OnPlayerAdded),
            GetPlayspace().PlayerRemovedEvent().Subscribe(HandlePlayerRemoved)
        }

        # Covers players already present when Verse starts and join-in-progress initialization races.
        for (ExistingPlayer : GetPlayspace().GetPlayers()):
            OnPlayerAdded(ExistingPlayer)

    OnEnd<override>() : void =
        for (Subscription : DeviceSubscriptions):
            Subscription.Cancel()
        for (Player -> Subscriptions : PlayerSubscriptions):
            for (Subscription : Subscriptions):
                Subscription.Cancel()
        set DeviceSubscriptions = array{}
        set PlayerSubscriptions = map{}
        set SingleOfferHandlers = array{}
        set GrantedItemFlags = map{}
        set OffersForSale = array{}
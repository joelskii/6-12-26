using { /Verse.org/Simulation }
using { /Verse.org/SceneGraph }
using { /Fortnite.com/Devices }
using { /Fortnite.com/Playspaces }
using { /UnrealEngine.com/Temporary/Diagnostics }

duck_collected_payload<public> := class:
    Agent<public> : agent
    DuckID<public> : int
    DuckName<public> : string

DuckButtonShowMessage<localizes> : message = "Check Collection"
DuckDisplayEmptyMessage<localizes> : message = "Displaying Nothing"
DuckDisplayOwnerMessage<localizes>(Owner : player) : message = "Displaying {Owner}'s Ducky's"
DuckNameMessage<localizes>(DuckName : string) : message = "{DuckName}"
DuckMissingMessage<localizes> : message = "Missing"

duck_collection_manager<public> := class<final_super>(component):

    var DuckPropMap : [int][]creative_prop = map{}
    var DuckBillboardMap : [int][]billboard_device = map{}
    var DuckNameMap : [int]string = map{}

    # This is a session cache of each player's persistent IDs. It is keyed by player,
    # never globally shared between players.
    var CollectedFlags : [player][int]logic = map{}
    var UnlockedZoneFlags : [player][int]logic = map{}

    # The showcase props are one shared physical display. OwnerPlayer records whose
    # personal collection is currently being shown to everybody in the playspace.
    var OwnerPlayer : ?player = false
    var PropsVisible : logic = false
    var ToggleRegistered : logic = false
    var MainBillboardRegistered : logic = false
    var FeedbackListenerRegistered : logic = false
    var ToggleButton : ?button_device = false
    var MainBillboard : ?billboard_device = false

    var MainPlayerReference : ?player_reference_device = false
    var MainPlayerReferenceRegistered : logic = false

    DuckCollectedEvent<public> : event(duck_collected_payload) = event(duck_collected_payload){}
    DuckCollectionLoadedEvent<public> : event(player) = event(player){}

    var MySubscriptions : []cancelable = array{}

    RegisterMainPlayerReference<public>(Device : player_reference_device) : void =
        if (MainPlayerReferenceRegistered = false):
            set MainPlayerReference = option{Device}
            set MainPlayerReferenceRegistered = true
            Print("duck_collection_manager: main player reference registered")
        else:
            Print("duck_collection_manager: main player reference was already registered")

    RegisterProp<public>(ID : int, Prop : creative_prop) : void =
        var Props : []creative_prop = array{}
        if (Existing := DuckPropMap[ID]):
            set Props = Existing
        set Props += array{Prop}
        if (set DuckPropMap[ID] = Props):
            Print("duck_collection_manager: registered display prop for duck {ID}")
        Prop.Hide()

    RegisterDuckBillboard<public>(ID : int, Billboard : billboard_device, DuckName : string) : void =
        var Billboards : []billboard_device = array{}
        if (Existing := DuckBillboardMap[ID]):
            set Billboards = Existing
        set Billboards += array{Billboard}
        if (set DuckBillboardMap[ID] = Billboards) {}
        if (set DuckNameMap[ID] = DuckName) {}
        Billboard.SetText(DuckNameMessage(DuckName))
        Billboard.HideText()

    UpdateBillboardName<public>(ID : int, DuckName : string) : void =
        if (set DuckNameMap[ID] = DuckName) {}
        if (Billboards := DuckBillboardMap[ID]):
            for (Billboard : Billboards):
                Billboard.SetText(DuckNameMessage(DuckName))

    RegisterMainBillboard<public>(Billboard : billboard_device) : void =
        if (MainBillboardRegistered = false):
            set MainBillboard = option{Billboard}
            set MainBillboardRegistered = true
            Billboard.SetText(DuckDisplayEmptyMessage)
            Billboard.ShowText()
            Print("duck_collection_manager: main billboard registered")
        else:
            Print("duck_collection_manager: main billboard was already registered")

    RegisterToggleButton<public>(Button : button_device) : void =
        if (ToggleRegistered = false):
            set ToggleButton = option{Button}
            set MySubscriptions += array{Button.InteractedWithEvent.Subscribe(HandleToggle)}
            set ToggleRegistered = true
            Button.SetInteractionText(DuckButtonShowMessage)
            Print("duck_collection_manager: toggle button registered")
        else:
            Print("duck_collection_manager: toggle button was already registered")

    ClaimFeedbackListener<public>() : logic =
        if (FeedbackListenerRegistered = false):
            set FeedbackListenerRegistered = true
            Print("duck_collection_manager: collection feedback listener registered")
            return true
        Print("duck_collection_manager: collection feedback listener was already registered")
        return false

    HasCollected<public>(Agent : agent, ID : int)<reads><decides> : void =
        Player := player[Agent]
        Player.IsActive[]
        PlayerFlags := CollectedFlags[Player]
        PlayerFlags[ID] = true

    HasUnlockedZone<public>(Player : player, ZoneID : int)<reads><decides> : void =
        Player.IsActive[]
        PlayerFlags := UnlockedZoneFlags[Player]
        PlayerFlags[ZoneID] = true

        
    GetCollectedCountForIDs<public>(Player : player, DuckIDs : []int) : int =
        if (not Player.IsActive[]):
            return 0
        var CollectedCount : int = 0
        if (PlayerFlags := CollectedFlags[Player]):
            for (ID : DuckIDs):
                if (PlayerFlags[ID] = true):
                    set CollectedCount += 1
        return CollectedCount

    CollectDuck<public>(Agent : agent, ID : int, DuckName : string) : void =
        if:
            Player := player[Agent]
            Player.IsActive[]
        then:
            var PlayerFlags : [int]logic = map{}
            if (ExistingFlags := CollectedFlags[Player]):
                set PlayerFlags = ExistingFlags
            if (PlayerFlags[ID] = true):
                Print("duck_collection_manager: player already collected duck {ID}; ignoring duplicate")
                return

            if (set PlayerFlags[ID] = true):
                if (set CollectedFlags[Player] = PlayerFlags):
                    UpdateBillboardName(ID, DuckName)
                    SavePlayerProgress(Player)
                    Print("{DuckName} (duck {ID}) collected and saved for its player!")
                    DuckCollectedEvent.Signal(duck_collected_payload{
                        Agent := Agent,
                        DuckID := ID,
                        DuckName := DuckName
                    })
                    if (DuckPropMap[ID]):
                        Print("duck_collection_manager: duck {ID} has a registered display prop")
                    else:
                        Print("duck_collection_manager: WARNING - duck {ID} has no registered display prop")

                    if (PropsVisible = true):
                        if (DisplayedOwner := OwnerPlayer?):
                            if (DisplayedOwner = Player):
                                ShowDuckDisplay(ID)
        else:
            Print("duck_collection_manager: WARNING - collecting agent was not a player")

    UnlockZoneForPlayer<public>(Player : player, ZoneID : int) : logic =
        if (not Player.IsActive[]):
            return false

        var PlayerZoneFlags : [int]logic = map{}
        if (ExistingFlags := UnlockedZoneFlags[Player]):
            set PlayerZoneFlags = ExistingFlags
        if (PlayerZoneFlags[ZoneID] = true):
            return true

        if (set PlayerZoneFlags[ZoneID] = true):
            if (set UnlockedZoneFlags[Player] = PlayerZoneFlags):
                SavePlayerProgress(Player)
                Print("duck_collection_manager: unlocked and saved zone {ZoneID} for player")
                return true
        Print("duck_collection_manager: ERROR - failed to unlock zone {ZoneID} for player")
        return false

    SavePlayerProgress(Player : player) : void =
        if (not Player.IsActive[]):
            Print("duck_collection_manager: skipped save because player is no longer active")
            return

        var CollectedIDs : []int = array{}

        if (PlayerFlags := CollectedFlags[Player]):
            for (ID -> WasCollected : PlayerFlags):
                if (WasCollected = true):
                    set CollectedIDs += array{ID}

        var UnlockedZoneIDs : []int = array{}
        if (PlayerZoneFlags := UnlockedZoneFlags[Player]):
            for (ZoneID -> WasUnlocked : PlayerZoneFlags):
                if (WasUnlocked = true):
                    set UnlockedZoneIDs += array{ZoneID}

        SaveSucceeded := SavePersistentDuckProgress(Player, CollectedIDs, UnlockedZoneIDs)
        if (SaveSucceeded?):
            Print("duck_collection_manager: saved {CollectedIDs.Length} ducks and {UnlockedZoneIDs.Length} zones")
        else:
            Print("duck_collection_manager: ERROR - failed to save duck progress")

    LoadPlayerProgress(Player : player) : void =
        if (not Player.IsActive[]):
            return
        InitializeSucceeded := InitializeDuckPlayer(Player)
        if (InitializeSucceeded = false):
            Print("duck_collection_manager: ERROR - failed to initialize duck persistence for player")
            return
        var PlayerFlags : [int]logic = map{}
        PersistentIDs := LoadPersistentDuckIDs(Player)
        for (ID : PersistentIDs):
            if (set PlayerFlags[ID] = true) {}
        var PlayerZoneFlags : [int]logic = map{}
        PersistentZoneIDs := LoadPersistentUnlockedZoneIDs(Player)
        for (ZoneID : PersistentZoneIDs):
            if (set PlayerZoneFlags[ZoneID] = true) {}

        if:
            set CollectedFlags[Player] = PlayerFlags
            set UnlockedZoneFlags[Player] = PlayerZoneFlags
        then:
            Print("duck_collection_manager: loaded {PersistentIDs.Length} ducks and {PersistentZoneIDs.Length} zones for player")

            DuckCollectionLoadedEvent.Signal(Player)

    HandleToggle(Agent : agent) : void =
        if:
            Player := player[Agent]
            Player.IsActive[]
        then:
            # Always show the interacting player's latest collection. If this player already owns
            # the display, this refreshes it. If another player owns it, this overrides their display.
            ShowCollectedProps(Player)

    ShowCollectedProps(Player : player) : void =
        if (not Player.IsActive[]):
            return
        HideAllProps()
        var PlayerFlags : [int]logic = map{}
        if (Existing := CollectedFlags[Player]):
            set PlayerFlags = Existing

        # Iterate props directly so props without billboards still show
        for (ID -> Props : DuckPropMap):
            if (PlayerFlags[ID] = true):
                ShowDuckDisplay(ID)

        # Handle billboards separately for missing ducks
        for (ID -> Billboards : DuckBillboardMap):
            if (PlayerFlags[ID] = false):
                for (Billboard : Billboards):
                    Billboard.SetText(DuckMissingMessage)
                    Billboard.ShowText()

        set OwnerPlayer = option{Player}
        set PropsVisible = true
        UpdateDisplayControls()

    ShowDuckDisplay(ID : int) : void =
        if (Props := DuckPropMap[ID]):
            for (Prop : Props):
                Prop.Show()
        if (Billboards := DuckBillboardMap[ID]):
            if (Name := DuckNameMap[ID]):
                for (Billboard : Billboards):
                    Billboard.SetText(DuckNameMessage(Name))
                    Billboard.ShowText()
            else:
                for (Billboard : Billboards):
                    Billboard.ShowText()

            ShowDuckBillboards(ID, Billboards)



    ShowDuckBillboards(ID : int, Billboards : []billboard_device) : void =
        if (Name := DuckNameMap[ID]):
            for (Billboard : Billboards):
                Billboard.SetText(DuckNameMessage(Name))
                Billboard.ShowText()
        else:
            for (Billboard : Billboards):
                Billboard.ShowText()

    HideAllProps() : void =
        for (ID -> Props : DuckPropMap):
            for (Prop : Props):
                Prop.Hide()
        for (ID -> Billboards : DuckBillboardMap):
            for (Billboard : Billboards):
                Billboard.HideText()
        set PropsVisible = false
        set OwnerPlayer = false
        UpdateDisplayControls()

    UpdateDisplayControls() : void =
        if (PropsVisible = true, DisplayedOwner := OwnerPlayer?):
            if (Button := ToggleButton?):
                Button.SetInteractionText(DuckButtonShowMessage)
            if (Billboard := MainBillboard?):
                Billboard.SetText(DuckDisplayOwnerMessage(DisplayedOwner))
                Billboard.ShowText()
            if (Ref := MainPlayerReference?):
                Ref.Register(DisplayedOwner)
        else:
            if (Button := ToggleButton?):
                Button.SetInteractionText(DuckButtonShowMessage)
            if (Billboard := MainBillboard?):
                Billboard.SetText(DuckDisplayEmptyMessage)
                Billboard.ShowText()
            if (Ref := MainPlayerReference?):
                Ref.Clear()

    PlayerJoined(Player : player) : void =
        if (Player.IsActive[]):
            LoadPlayerProgress(Player)

    PlayerLeft(Player : player) : void =
        if (DisplayedOwner := OwnerPlayer?):
            if (DisplayedOwner = Player):
                HideAllProps()
        RemovePlayerSessionData(Player)

    RemovePlayerSessionData(Player : player) : void =
        var NewCollectedFlags : [player][int]logic = map{}
        for (ExistingPlayer -> Flags : CollectedFlags, ExistingPlayer <> Player):
            if (set NewCollectedFlags[ExistingPlayer] = Flags) {}
        set CollectedFlags = NewCollectedFlags

        var NewUnlockedZoneFlags : [player][int]logic = map{}
        for (ExistingPlayer -> Flags : UnlockedZoneFlags, ExistingPlayer <> Player):
            if (set NewUnlockedZoneFlags[ExistingPlayer] = Flags) {}
        set UnlockedZoneFlags = NewUnlockedZoneFlags

    OnBeginSimulation<override>() : void =
        (super:)OnBeginSimulation()

    OnSimulate<override>()<suspends> : void =
        if (Playspace := Entity.GetPlayspaceForEntity[]):
            for (ExistingPlayer : Playspace.GetPlayers()):
                PlayerJoined(ExistingPlayer)
            set MySubscriptions += array{
                Playspace.PlayerAddedEvent().Subscribe(PlayerJoined),
                Playspace.PlayerRemovedEvent().Subscribe(PlayerLeft)
            }

    OnEndSimulation<override>() : void =
        for (Sub : MySubscriptions):
            Sub.Cancel()
        set MySubscriptions = array{}
        HideAllProps()
        set ToggleRegistered = false
        set MainBillboardRegistered = false
        set MainPlayerReferenceRegistered = false
        set MainPlayerReference = false
        set FeedbackListenerRegistered = false
        set ToggleButton = false
        set MainBillboard = false

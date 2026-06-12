using { /Fortnite.com/Devices }
using { /Fortnite.com/Playspaces }
using { /Fortnite.com/UI }
using { /UnrealEngine.com/Temporary/Diagnostics }
using { /UnrealEngine.com/Temporary/UI }
using { /Verse.org/Assets }
using { /Verse.org/SceneGraph }
using { /Verse.org/Simulation }

DuckCounterProgressMessage<localizes>(Collected : int, Total : int) : message = "{Collected}/{Total}"

# One collection area. Add one entry for City, one for Beach, and so on.
# DuckIDs must contain the IDs of only the ducks that belong to this area.
duck_collection_zone<public> := class<concrete>:
    @editable
    Zone<public> : mutator_zone_device = mutator_zone_device{}

    @editable
    DuckIDs<public> : []int = array{}

    @editable
    RemainingImage<public> : ?texture = false

# Keeps the zone index attached to a mutator-zone event subscription.
duck_zone_event_handler := class:
    CounterDevice : duck_counter_device
    ZoneIndex : int

    HandleEntered(Agent : agent) : void =
        CounterDevice.HandleZoneEntered(Agent, ZoneIndex)

    HandleExited(Agent : agent) : void =
        CounterDevice.HandleZoneExited(Agent, ZoneIndex)

duck_counter_device<public> := class(creative_device):
    @editable
    CollectionZones : []duck_collection_zone = array{}

    var CollectionManager : ?duck_collection_manager = false
    var PlayerWidgets : [player]ui.DuckyCounterUI = map{}
    var ActiveZoneIndexes : [player]int = map{}
    var ZoneEventHandlers : []duck_zone_event_handler = array{}
    var Subscriptions : []cancelable = array{}

    OnBegin<override>()<suspends> : void =
        Sleep(0.0)
        Sleep(0.0)
        if:
            SimulationEntity := Self.GetSimulationEntity[]
            Manager := (for (Comp : SimulationEntity.FindDescendantComponents(duck_collection_manager)) do Comp)[0]
        then:
            set CollectionManager = option{Manager}
            Print("duck_counter_device: central collection manager found")
            RegisterZones()
            set Subscriptions += array{
                GetPlayspace().PlayerAddedEvent().Subscribe(HandlePlayerAdded),
                GetPlayspace().PlayerRemovedEvent().Subscribe(HandlePlayerRemoved)
            }
            for (ExistingPlayer : GetPlayspace().GetPlayers()):
                HandlePlayerAdded(ExistingPlayer)
            spawn{WaitForDuckCollected(Manager)}
            spawn{WaitForCollectionLoaded(Manager)}
        else:
            Print("duck_counter_device: could not find central duck_collection_manager")

    RegisterZones() : void =
        for (ZoneIndex -> ZoneSettings : CollectionZones):
            Handler := duck_zone_event_handler{
                CounterDevice := Self,
                ZoneIndex := ZoneIndex
            }
            set ZoneEventHandlers += array{Handler}
            set Subscriptions += array{
                ZoneSettings.Zone.AgentEntersEvent.Subscribe(Handler.HandleEntered),
                ZoneSettings.Zone.AgentExitsEvent.Subscribe(Handler.HandleExited)
            }

    HandlePlayerAdded(Player : player) : void =
        if (not Player.IsActive[]):
            return
        for (ZoneIndex -> ZoneSettings : CollectionZones):
            if (ZoneSettings.Zone.IsInVolume[Player]):
                HandleZoneEntered(Player, ZoneIndex)
                return

    HandlePlayerRemoved(Player : player) : void =
        RemoveCounterUI(Player)
        RemovePlayerFromActiveZones(Player)
        RemovePlayerWidgetReference(Player)

    HandleZoneEntered<public>(Agent : agent, ZoneIndex : int) : void =
        if:
            Player := player[Agent]
            Player.IsActive[]
            CollectionZones[ZoneIndex]
        then:
            if (set ActiveZoneIndexes[Player] = ZoneIndex):
                ShowCounterUI(Player)

    HandleZoneExited<public>(Agent : agent, ZoneIndex : int) : void =
        if (Player := player[Agent], Player.IsActive[], CurrentZoneIndex := ActiveZoneIndexes[Player]):
            # If zones overlap and another zone became active after this one, leaving
            # the older zone must not remove the newer zone's counter.
            if (CurrentZoneIndex = ZoneIndex):
                RemoveCounterUI(Player)
                RemovePlayerFromActiveZones(Player)
                # If collection zones overlap, immediately fall back to another zone
                # that still contains the player.
                for (FallbackZoneIndex -> FallbackZoneSettings : CollectionZones, FallbackZoneIndex <> ZoneIndex):
                    if (FallbackZoneSettings.Zone.IsInVolume[Player]):
                        HandleZoneEntered(Player, FallbackZoneIndex)
                        return

    WaitForDuckCollected(Manager : duck_collection_manager)<suspends> : void =
        loop:
            Payload := Manager.DuckCollectedEvent.Await()
            if (Player := player[Payload.Agent], Player.IsActive[], ActiveZoneIndexes[Player]):
                RefreshCounterUI(Player)

    WaitForCollectionLoaded(Manager : duck_collection_manager)<suspends> : void =
        loop:
            Player := Manager.DuckCollectionLoadedEvent.Await()
            if (Player.IsActive[], ActiveZoneIndexes[Player]):
                RefreshCounterUI(Player)

    ShowCounterUI(Player : player) : void =
        if (Player.IsActive[], PlayerUI := GetPlayerUI[Player]):
            if (ExistingWidget := PlayerWidgets[Player]):
                RefreshCounterUI(Player)
            else:
                NewWidget := ui.DuckyCounterUI{}
                if (set PlayerWidgets[Player] = NewWidget):
                    RefreshCounterUI(Player)
                    PlayerUI.AddWidget(NewWidget, player_ui_slot{InputMode := ui_input_mode.None})

    RefreshCounterUI(Player : player) : void =
        if:
            Player.IsActive[]
            Manager := CollectionManager?
            ZoneIndex := ActiveZoneIndexes[Player]
            ZoneSettings := CollectionZones[ZoneIndex]
            Widget := PlayerWidgets[Player]
        then:
            CollectedCount := Manager.GetCollectedCountForIDs(Player, ZoneSettings.DuckIDs)
            set Widget.RemainingCount = DuckCounterProgressMessage(CollectedCount, ZoneSettings.DuckIDs.Length)
            if (ZoneImage := ZoneSettings.RemainingImage?):
                set Widget.RemainingImage = ZoneImage

    RemoveCounterUI(Player : player) : void =
        if (Player.IsActive[], PlayerUI := GetPlayerUI[Player], Widget := PlayerWidgets[Player]):
            PlayerUI.RemoveWidget(Widget)
        RemovePlayerWidgetReference(Player)

    RemovePlayerFromActiveZones(Player : player) : void =
        var NewActiveZoneIndexes : [player]int = map{}
        for (ExistingPlayer -> ZoneIndex : ActiveZoneIndexes, ExistingPlayer <> Player):
            if (set NewActiveZoneIndexes[ExistingPlayer] = ZoneIndex) {}
        set ActiveZoneIndexes = NewActiveZoneIndexes

    RemovePlayerWidgetReference(Player : player) : void =
        var NewPlayerWidgets : [player]ui.DuckyCounterUI = map{}
        for (ExistingPlayer -> Widget : PlayerWidgets, ExistingPlayer <> Player):
            if (set NewPlayerWidgets[ExistingPlayer] = Widget) {}
        set PlayerWidgets = NewPlayerWidgets

    OnEnd<override>() : void =
        for (Player -> Widget : PlayerWidgets):
            if (Player.IsActive[], PlayerUI := GetPlayerUI[Player]):
                PlayerUI.RemoveWidget(Widget)
        for (Subscription : Subscriptions):
            Subscription.Cancel()
        set PlayerWidgets = map{}
        set ActiveZoneIndexes = map{}
        set ZoneEventHandlers = array{}
        set Subscriptions = array{}
        set CollectionManager = false
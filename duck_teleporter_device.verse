using { /Fortnite.com/Devices }
using { /Fortnite.com/Playspaces }
using { /Verse.org/SceneGraph }
using { /Verse.org/Simulation }
using { /UnrealEngine.com/Temporary/Diagnostics }

DuckTeleporterUseMessage<localizes> : message = "Travel"

# One per-player progression gate. RequiredDuckIDs are the ducks that must all be collected.
# UnlockZoneID is a stable persistence key; never reuse an ID for a different destination after publish.
duck_zone_teleporter<public> := class<concrete>:
    @editable
    UnlockZoneID<public> : int = 0

    @editable
    RequiredDuckIDs<public> : []int = array{}

    # Players interact with this button, and Verse validates only that player's saved progress.
    @editable
    UseButton<public> : button_device = button_device{}

    # Keep the teleporter device enabled in UEFN. Verse invokes Activate only for an eligible player.
    @editable
    Teleporter<public> : teleporter_device = teleporter_device{}

duck_teleporter_button_handler := class:
    TeleporterDevice : duck_teleporter_device
    TeleporterIndex : int

    HandleInteracted(Agent : agent) : void =
        TeleporterDevice.HandleTeleportRequested(Agent, TeleporterIndex)

duck_teleporter_device<public> := class(creative_device):
    @editable
    ZoneTeleporters : []duck_zone_teleporter = array{}

    var CollectionManager : ?duck_collection_manager = false
    var ButtonHandlers : []duck_teleporter_button_handler = array{}
    var Subscriptions : []cancelable = array{}

    OnBegin<override>()<suspends> : void =
        Sleep(0.0)
        Sleep(0.0)
        if:
            SimulationEntity := Self.GetSimulationEntity[]
            Manager := (for (Comp : SimulationEntity.FindDescendantComponents(duck_collection_manager)) do Comp)[0]
        then:
            set CollectionManager = option{Manager}
            RegisterTeleporters()
            set Subscriptions += array{
                GetPlayspace().PlayerAddedEvent().Subscribe(HandlePlayerAdded),
                GetPlayspace().PlayerRemovedEvent().Subscribe(HandlePlayerRemoved)
            }
            for (ExistingPlayer : GetPlayspace().GetPlayers()):
                HandlePlayerAdded(ExistingPlayer)
            spawn{WaitForDuckCollected(Manager)}
            spawn{WaitForCollectionLoaded(Manager)}
            Print("duck_teleporter_device: central collection manager found")
        else:
            Print("duck_teleporter_device: could not find central duck_collection_manager")

    RegisterTeleporters() : void =
        for (TeleporterIndex -> Settings : ZoneTeleporters):
            Settings.UseButton.SetInteractionText(DuckTeleporterUseMessage)
            Handler := duck_teleporter_button_handler{
                TeleporterDevice := Self,
                TeleporterIndex := TeleporterIndex
            }
            set ButtonHandlers += array{Handler}
            set Subscriptions += array{Settings.UseButton.InteractedWithEvent.Subscribe(Handler.HandleInteracted)}

    HandlePlayerAdded(Player : player) : void =
        if (Player.IsActive[]):
            RefreshUnlocksForPlayer(Player)

    HandlePlayerRemoved(Player : player) : void =
        # This device owns no player-keyed session state. The manager clears its caches on removal.
        Print("duck_teleporter_device: player left; no teleporter session state retained")

    WaitForDuckCollected(Manager : duck_collection_manager)<suspends> : void =
        loop:
            Payload := Manager.DuckCollectedEvent.Await()
            if:
                Player := player[Payload.Agent]
                Player.IsActive[]
            then:
                RefreshUnlocksForPlayer(Player)

    WaitForCollectionLoaded(Manager : duck_collection_manager)<suspends> : void =
        loop:
            Player := Manager.DuckCollectionLoadedEvent.Await()
            if (Player.IsActive[]):
                RefreshUnlocksForPlayer(Player)

    RefreshUnlocksForPlayer(Player : player) : void =
        if:
            Player.IsActive[]
            Manager := CollectionManager?
        then:
            for (Settings : ZoneTeleporters):
                if (Settings.RequiredDuckIDs.Length > 0):
                    CollectedCount := Manager.GetCollectedCountForIDs(Player, Settings.RequiredDuckIDs)
                    if (CollectedCount = Settings.RequiredDuckIDs.Length):
                        Manager.UnlockZoneForPlayer(Player, Settings.UnlockZoneID)

    HandleTeleportRequested<public>(Agent : agent, TeleporterIndex : int) : void =
        if:
            Player := player[Agent]
            Player.IsActive[]
            Manager := CollectionManager?
            Settings := ZoneTeleporters[TeleporterIndex]
        then:
            # Reconcile immediately in case this interaction and the final collect happen together.
            if (Settings.RequiredDuckIDs.Length > 0):
                CollectedCount := Manager.GetCollectedCountForIDs(Player, Settings.RequiredDuckIDs)
                if (CollectedCount = Settings.RequiredDuckIDs.Length):
                    Manager.UnlockZoneForPlayer(Player, Settings.UnlockZoneID)

            if (Manager.HasUnlockedZone[Player, Settings.UnlockZoneID]):
                Settings.Teleporter.Activate(Player)
                Print("duck_teleporter_device: activated zone {Settings.UnlockZoneID} teleporter for player")
            else:
                Print("duck_teleporter_device: player has not unlocked zone {Settings.UnlockZoneID}")

    OnEnd<override>() : void =
        for (Subscription : Subscriptions):
            Subscription.Cancel()
        set Subscriptions = array{}
        set ButtonHandlers = array{}
        set CollectionManager = false
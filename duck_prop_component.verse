using { /Verse.org/Simulation }
using { /Fortnite.com/Characters }
using { /Fortnite.com/Devices }
using { /Fortnite.com/UI }
using { /Verse.org/SceneGraph }
using { /UnrealEngine.com/Temporary/Diagnostics }
using { /UnrealEngine.com/Temporary/UI }
using { /Verse.org/Assets}

DuckObtainedMessage<localizes>(DuckName : string) : message = "{DuckName} Ducky"

duck_prop_material_override<public> := class<concrete>:

    @editable

    PropIndex<public> : int = 0
    @editable
    MaterialIndex<public> : int = 0
    @editable
    DuckMaterial<public> : ?material = false

duck_prop_device<public> := class(creative_device):

    # DuckIDs and Props use matching indexes.
    # Billboards are registered via DuckBillboards array of duck_billboard_entry.
    @editable
    DuckIDs : []int = array{}

    @editable
    Props : []creative_prop = array{}

    @editable
    DuckBillboards : []duck_billboard_entry = array{}

    @editable
    StartupMaterialOverrides : []duck_prop_material_override = array{}

    @editable
    MainDisplayBillboard : billboard_device = billboard_device{}

    @editable
    MainDisplayPlayerReference : player_reference_device = player_reference_device{}

    @editable
    ToggleButton : button_device = button_device{}

    @editable
    CollectAudio : audio_player_device = audio_player_device{}

    @editable
    CollectEffectAsset : creative_prop_asset = DefaultCreativePropAsset

    @editable
    CollectEffectDuration : float = 3.0

    RegisterWithManager(Manager : duck_collection_manager) : void =
        Manager.RegisterToggleButton(ToggleButton)
        Manager.RegisterMainBillboard(MainDisplayBillboard)
        Manager.RegisterMainPlayerReference(MainDisplayPlayerReference)
        FeedbackListenerClaimed := Manager.ClaimFeedbackListener()
        if (FeedbackListenerClaimed?):
            spawn{WaitForDuckCollected(Manager)}
        for (Index -> ID : DuckIDs):
            if (Prop := Props[Index]):
                Manager.RegisterProp(ID, Prop)
            else:
                Print("duck_prop_device: WARNING - duck {ID} has no matching prop")
        for (Entry : DuckBillboards):
            Manager.RegisterDuckBillboard(Entry.DuckID, Entry.Billboard, Entry.DuckName)

    ApplyStartupMaterials() : void =
        for (Override : StartupMaterialOverrides):
            if:
                Prop := Props[Override.PropIndex]
                Prop.IsValid[]
                MaterialToUse := Override.DuckMaterial?
            then:
                Prop.SetMaterial(MaterialToUse, ?Index := Override.MaterialIndex)
                Print("duck_prop_device: initialized material {Override.MaterialIndex} on prop {Override.PropIndex}")
            else:
                Print("duck_prop_device: WARNING - invalid startup material override for prop {Override.PropIndex}")

    WaitForDuckCollected(Manager : duck_collection_manager)<suspends> : void =
        loop:
            Payload := Manager.DuckCollectedEvent.Await()
            HandleDuckCollected(Payload)

    HandleDuckCollected(Payload : duck_collected_payload) : void =
        if:
            Player := player[Payload.Agent]
            Player.IsActive[]
        then:
            CollectAudio.Play(Player)
            spawn{ShowCollectEffect(Player)}
            spawn{ShowObtainedUI(Player, Payload.DuckName)}

    ShowCollectEffect(Agent : agent)<suspends> : void =
        if:
            Player := player[Agent]
            Player.IsActive[]
            FortCharacter := Player.GetFortCharacter[]
            SpawnedEffect := SpawnProp(CollectEffectAsset, FortCharacter.GetTransform())(0)?
        then:
            var EffectDuration : float = 3.0
            if (CollectEffectDuration > 0.0):
                set EffectDuration = CollectEffectDuration
            Sleep(EffectDuration)
            if (SpawnedEffect.IsValid[]):
                SpawnedEffect.Dispose()
        else:
            Print("duck_prop_device: WARNING - could not spawn collection effect prop")

    ShowObtainedUI(Agent : agent, DuckName : string)<suspends> : void =
        if:
            Player := player[Agent]
            Player.IsActive[]
            PlayerUI := GetPlayerUI[Player]
        then:
            ObtainedWidget := ui.ObtainedUI{}
            set ObtainedWidget.CollectedText = DuckObtainedMessage(DuckName)
            set ObtainedWidget.OpenAnim = 1.0
            PlayerUI.AddWidget(ObtainedWidget, player_ui_slot{InputMode := ui_input_mode.None})
            set ObtainedWidget.OpenAnim = 0.0
            Sleep(2.0)
            PlayerUI.RemoveWidget(ObtainedWidget)
            if (Player.IsActive[]):
                PlayerUI.RemoveWidget(ObtainedWidget)

    OnBegin<override>()<suspends> : void =
        Sleep(0.0)
        Sleep(0.0)
        Sleep(0.0)
        ApplyStartupMaterials()
        for (Prop : Props):
            Prop.Hide()
        for (Entry : DuckBillboards):
            Entry.Billboard.HideText()

        # Creative devices can reliably access Scene Graph through the simulation root.
        Sleep(0.0)
        Sleep(0.0)
        if:
            SimulationEntity := Self.GetSimulationEntity[]
            Manager := (for(Comp : SimulationEntity.FindDescendantComponents(duck_collection_manager)) do Comp)[0]
        then:
            Print("duck_prop_device: collection manager found from simulation root")
            RegisterWithManager(Manager)
        else:
            Print("duck_prop_device: could not find duck_collection_manager from simulation root")

using { /Verse.org/Simulation }
using { /Verse.org/SceneGraph }
using { /UnrealEngine.com/Temporary/Diagnostics }

CollectMsg<localizes> : message = "Collect Ducky"
AlreadyCollectedMsg<localizes> : message = "Already Obtained"

duck_collect_component<public> := class<final_super>(interactable_component):

    @editable
    DuckID<public> : int = 0

    @editable
    DuckName<public> : string = "Rubber Ducky"

    var mPlayerComp : ?duck_collection_manager = false

    InteractMessage<override>(Agent : agent)<reads><decides> : message =
        if:
            Player := player[Agent]
            Player.IsActive[]
            PlayerComp := mPlayerComp?
            not PlayerComp.HasCollected[Player, DuckID]
        then:
            CollectMsg
        else:
            AlreadyCollectedMsg

    WaitForCollect()<suspends> : void =
        loop:
            Agent : agent = Self.SucceededEvent.Await()
            if:
                Player := player[Agent]
                Player.IsActive[]
                PlayerComp := mPlayerComp?
            then:
                PlayerComp.CollectDuck(Player, DuckID, DuckName)
            Sleep(0.0)

    OnBeginSimulation<override>() : void =
        (super:)OnBeginSimulation()

    OnSimulate<override>()<suspends> : void =
        Sleep(0.0)
        Sleep(0.0)
        if:
            SimulationEntity := Entity.GetSimulationEntity[]
            PlayerComp := (for(Comp : SimulationEntity.FindDescendantComponents(duck_collection_manager)) do Comp)[0]
        then:
            set mPlayerComp = option{PlayerComp}
            Print("duck_collect_component: central collection manager found")
        else:
            Print("duck_collect_component: could not find central duck_collection_manager")
        spawn{WaitForCollect()}

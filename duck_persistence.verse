using { /Verse.org/Simulation }

# ====================================================================================================
# DUCK GAME PERSISTENCE ONLY
# ====================================================================================================
#
# This file is completely independent from Full_Persistence.verse and every other game system.
# The weak_map is keyed by player, so every player receives a separate persistent collection.
# Only stable DuckID integers are saved. Duck names, props, and billboards remain editable content.

duck_player_collection_data<public> := class<final><persistable>:
    Version<public> : int = 1
    CollectedDuckIDs<public> : []int = array{}
    UnlockedZoneIDs<public> : []int = array{}

# Copy constructor used when this duck-only persistence schema gains more fields in the future.
MakeDuckPlayerCollectionData<constructor>(OldData : duck_player_collection_data)<transacts> := duck_player_collection_data:
    Version := OldData.Version
    CollectedDuckIDs := OldData.CollectedDuckIDs
    UnlockedZoneIDs := OldData.UnlockedZoneIDs

# One persistent record per player. Although the weak_map is module-scoped, its values are not
# shared: DuckCollectionPersistence[Player1] and DuckCollectionPersistence[Player2] are different.
var DuckCollectionPersistence : weak_map(player, duck_player_collection_data) = map{}

InitializeDuckPlayer<public>(Player : player) : logic =
    if (not Player.IsActive[]):
        return false
    if (DuckCollectionPersistence[Player]):
        return true
    if (set DuckCollectionPersistence[Player] = duck_player_collection_data{}):
        return true
    return false

LoadPersistentDuckIDs<public>(Player : player) : []int =
    if:
        Player.IsActive[]
        PlayerData := DuckCollectionPersistence[Player]
    then:
        return PlayerData.CollectedDuckIDs
    return array{}

LoadPersistentUnlockedZoneIDs<public>(Player : player) : []int =
    if:
        Player.IsActive[]
        PlayerData := DuckCollectionPersistence[Player]
    then:
        return PlayerData.UnlockedZoneIDs
    return array{}

SavePersistentDuckProgress<public>(Player : player, CollectedDuckIDs : []int, UnlockedZoneIDs : []int) : logic =
    if (not Player.IsActive[]):
        return false

    var ExistingData : duck_player_collection_data = duck_player_collection_data{}
    if (PlayerData := DuckCollectionPersistence[Player]):
        set ExistingData = MakeDuckPlayerCollectionData(PlayerData)

    NewData := duck_player_collection_data{
        Version := 2
        CollectedDuckIDs := CollectedDuckIDs
        UnlockedZoneIDs := UnlockedZoneIDs
        MakeDuckPlayerCollectionData<constructor>(ExistingData)
    }
    if:
        FitsInPlayerMap[NewData]
                set DuckCollectionPersistence[Player] = NewData
    then:
        return true
    return false


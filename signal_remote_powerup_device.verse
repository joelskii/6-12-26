using { /Fortnite.com/Devices }
using { /Fortnite.com/Playspaces }
using { /UnrealEngine.com/Temporary/Diagnostics }
using { /Verse.org/Simulation }

# Two completely independent, per-player Signal Remote controls:
#   - Primary/left signal turns the selected effect ON.
#   - Secondary/right signal turns the selected effect OFF.
#
# Speed uses paired Movement Modulators. Jump/low gravity uses a Player Movement Settings device,
# which stays applied to that player for every jump until the secondary/right signal removes it.
signal_remote_powerup_device<public> := class(creative_device):
    @editable
    SpeedRemoteManager : signal_remote_manager_device = signal_remote_manager_device{}

    @editable
    SpeedOnModulator : movement_modulator_device = movement_modulator_device{}

    @editable
    SpeedOffModulator : movement_modulator_device = movement_modulator_device{}

    @editable
    JumpRemoteManager : signal_remote_manager_device = signal_remote_manager_device{}

    # Configure this device with the jump height, gravity, fall speed, and other movement settings
    # you want while jump mode is enabled. Set Add to Players on Start to Off.
    @editable
    JumpMovementSettings : player_movement_settings_device = player_movement_settings_device{}

    # These maps are session-only and keyed by player, so each player controls only their own effects.
    var SpeedEnabled : [player]logic = map{}
    var JumpEnabled : [player]logic = map{}
    var Subscriptions : []cancelable = array{}

    EnableSpeed(Agent : agent) : void =
        if:
            Player := player[Agent]
            Player.IsActive[]
        then:
            if (SpeedEnabled[Player] = true):
                return
            SpeedOnModulator.Activate(Player)
            SetSpeedEnabled(Player, true)
            Print("signal_remote_powerup_device: speed ON for player")

    DisableSpeed(Agent : agent) : void =
        if:
            Player := player[Agent]
            Player.IsActive[]
        then:
            if (SpeedEnabled[Player] = false):
                return
            SpeedOffModulator.Activate(Player)
            SetSpeedEnabled(Player, false)
            Print("signal_remote_powerup_device: speed OFF for player")

    EnableJump(Agent : agent) : void =
        if:
            Player := player[Agent]
            Player.IsActive[]
        then:
            if (JumpEnabled[Player] = true):
                return
            JumpMovementSettings.AddTo(Player)
            SetJumpEnabled(Player, true)
            Print("signal_remote_powerup_device: persistent jump settings ON for player")

    DisableJump(Agent : agent) : void =
        if:
            Player := player[Agent]
            Player.IsActive[]
        then:
            if (JumpEnabled[Player] = false):
                return
            JumpMovementSettings.RemoveFrom(Player)
            SetJumpEnabled(Player, false)
            Print("signal_remote_powerup_device: persistent jump settings OFF for player")

    SetSpeedEnabled(Player : player, IsEnabled : logic) : void =
        var NewSpeedEnabled : [player]logic = map{}
        for (ExistingPlayer -> ExistingValue : SpeedEnabled, ExistingPlayer <> Player):
            if (set NewSpeedEnabled[ExistingPlayer] = ExistingValue) {}
        if (IsEnabled = true):
            if (set NewSpeedEnabled[Player] = true) {}
        set SpeedEnabled = NewSpeedEnabled

    SetJumpEnabled(Player : player, IsEnabled : logic) : void =
        var NewJumpEnabled : [player]logic = map{}
        for (ExistingPlayer -> ExistingValue : JumpEnabled, ExistingPlayer <> Player):
            if (set NewJumpEnabled[ExistingPlayer] = ExistingValue) {}
        if (IsEnabled = true):
            if (set NewJumpEnabled[Player] = true) {}
        set JumpEnabled = NewJumpEnabled

    HandlePlayerRemoved(Player : player) : void =
        # Player.IsActive[] is expected to fail after removal, so only clear session bookkeeping here.
        SetSpeedEnabled(Player, false)
        SetJumpEnabled(Player, false)

    OnBegin<override>()<suspends> : void =
        set Subscriptions += array{
            SpeedRemoteManager.PrimarySignalEvent.Subscribe(EnableSpeed),
            SpeedRemoteManager.SecondarySignalEvent.Subscribe(DisableSpeed),
            JumpRemoteManager.PrimarySignalEvent.Subscribe(EnableJump),
            JumpRemoteManager.SecondarySignalEvent.Subscribe(DisableJump),
            GetPlayspace().PlayerRemovedEvent().Subscribe(HandlePlayerRemoved)
        }
        Print("signal_remote_powerup_device: primary/left = ON, secondary/right = OFF")

    OnEnd<override>() : void =
        # Restore normal movement for active players before shutting down the device.
        for (Player -> IsEnabled : SpeedEnabled):
            if (IsEnabled = true, Player.IsActive[]):
                SpeedOffModulator.Activate(Player)
        for (Player -> IsEnabled : JumpEnabled):
            if (IsEnabled = true, Player.IsActive[]):
                JumpMovementSettings.RemoveFrom(Player)

        for (Subscription : Subscriptions):
            Subscription.Cancel()
        set Subscriptions = array{}
        set SpeedEnabled = map{}
        set JumpEnabled = map{}
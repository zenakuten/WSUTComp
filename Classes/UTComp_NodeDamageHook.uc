class UTComp_NodeDamageHook extends Actor;

// The server's one hook for node damage (UTComp_ONSGameRules.NodeDamageHook): every
// ONSPowerCore's TakeDamageEvent triggers it. It reports to the player who did the damage and
// to spectators watching them. It used to be one hook per BS_xPlayer, each checking whether the
// event was for its owner, so every event ran one Trigger call per connected player.
function Trigger(Actor Other, Pawn EventInstigator)
{
    local ONSPowerCore N;
    local Controller C, InstigatorController;
    local BS_xPlayer player;
    local UTComp_ONSPlayerReplicationInfo ONSPRI;

    if (EventInstigator == None)
        return;

    N = ONSPowerCore(Other);
    if (N == None)
        return;

    InstigatorController = EventInstigator.Controller;
    player = BS_xPlayer(InstigatorController);
    if (player != None)
    {
        player.DamageIndicatorHit(N.AccumulatedDamage, N, EventInstigator);
        player.ClientGroupDamageSound(N.AccumulatedDamage, true);
        ONSPRI = UTComp_ONSPlayerReplicationInfo(player.PlayerReplicationInfo);
        if (ONSPRI != None)
            ONSPRI.NodeDamagePoints += (float(N.AccumulatedDamage) / N.DamageCapacity * N.Score);
    }

    for (C = Level.ControllerList; C != None; C = C.NextController)
    {
        if (C.PlayerReplicationInfo != None && C.PlayerReplicationInfo.bOnlySpectator && C != InstigatorController)
        {
            player = BS_xPlayer(C);
            if (player != None && player.ViewTarget == EventInstigator)
            {
                player.DamageIndicatorHit(N.AccumulatedDamage, N, EventInstigator);
                player.ClientGroupDamageSound(N.AccumulatedDamage, true);
            }
        }
    }
}

defaultproperties
{
    bHidden=true;
    RemoteRole=ROLE_None
    // Tag ('UTComp_ONSNodeDamaged') is set after Spawn in UTComp_ONSGameRules.OPInitialise:
    // Spawn() replaces any default Tag with the class name
}

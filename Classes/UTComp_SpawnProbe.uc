// Stand-in for a player pawn about to be spawned at a PlayerStart (see
// UTComp_ONSPlayerReplicationInfo.FindVehicleStart). Spawn() runs the same native checks for it
// as for the pawn (FindSpot, then CheckEncroachment with EncroachingOn below), so it fails exactly
// where the pawn's spawn would. Destroy it straight away if it spawns.
class UTComp_SpawnProbe extends Actor;

var byte SpawnVehicleTeam; // set on the class default for one search; 255 = off

// Pawn.EncroachingOn for a pawn with no Controller yet, which is how RestartPlayer spawns it:
// any pawn in the way (players, bots and vehicles) blocks the spawn. With SpawnVehicleTeam set,
// that team's vehicles don't, matching UTComp_xPawn.EncroachingOn.
event bool EncroachingOn(Actor Other)
{
	if (SpawnVehicleTeam != 255 && Vehicle(Other) != None && Vehicle(Other).Team == SpawnVehicleTeam)
		return false;
	return Other.bWorldGeometry || Other.bBlocksTeleport || Pawn(Other) != None;
}

defaultproperties
{
	SpawnVehicleTeam=255

	// xPawn's size and blocking flags
	CollisionRadius=25.0
	CollisionHeight=44.0
	bCollideActors=True
	bCollideWorld=True
	bBlockActors=True
	bBlockKarma=False
	bProjTarget=False

	DrawType=DT_None
	bHidden=True
	RemoteRole=ROLE_None
	bGameRelevant=True
}

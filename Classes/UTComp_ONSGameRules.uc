
Class UTComp_ONSGameRules extends GameRules;

//var ONSPlusGameReplicationInfo OPGRI;
//var ONSPlusMutator MutatorOwner;

//var config bool bEnableEndRoundCheckScore;  // flag to use end round fix or not Removed pooty 03/2023
var config bool bDebugRules;  // general debug

var GameReplicationInfo OPGRI;
var MutUTComp MutatorOwner;

var array<UTComp_ONSTriggerHook> NodeMonitors;
var array<UTComp_ONSTriggerHook> VehicleSpawnMonitors;

// Server's only node damage hook (TakeDamageEvent 'UTComp_ONSNodeDamaged'), shared by all players
var UTComp_NodeDamageHook NodeDamageHook;


// var float DamageScoreQuota;
var float IsolateBonusPctPerNode;

// uhg
var bool bHookedNodes;

delegate NotifyUpdateLinkStateHook(ONSPowerCore Node);


// Nasty hacks to monitor when a node is destroyed (for the bonus score you get when isolating nodes), also added code for the enhanced radar map
function OPInitialise()
{
	local NavigationPoint n;
	local array<Name> IteratedNames, VFIteratedNames;
	local int i, j;
	local bool bContinue;
	local ONSVehicleFactory VF;

	if (MutatorOwner == none)
	{
        MutatorOwner=MutUTComp(Owner);
	}

	if (MutatorOwner == none)
	{
		Log("ERROR: UTComp_ONSGameRules.MutatorOwner IS NONE IN OPInitialise", 'WSUTComp_Error');
		return;
	}
	
	if (ONSOnslaughtGame(level.game) == none)
		return;

    IsolateBonusPctPerNode=MutatorOwner.RepInfo.NodeIsolateBonusPct;

	// Spawn() sets Tag to the class name (ULevel::SpawnActor), so the event name is set after it
	if (NodeDamageHook == none)
	{
		NodeDamageHook = Spawn(Class'UTComp_NodeDamageHook');
		NodeDamageHook.Tag = 'UTComp_ONSNodeDamaged';
	}

	// Setup the node monitors
	if (true)
	{
		for (n=Level.NavigationPointList; n!=none; n=n.NextNavigationPoint)
		{
            if(ONSPowerCore(n) != none)
            {
                // snarf
                // event is triggered when node is damaged, used for hit sound
                ONSPowerCore(n).TakeDamageEvent = 'UTComp_ONSNodeDamaged';
                ONSPowerCore(n).DamageEventThreshold = 8;                 
            }

			if (ONSPowerNode(n) != none)
			{
                //setup new score (snarf)
                ONSPowerNode(n).Score = MutatorOwner.RepInfo.PowerNodeScore;

                //setup newnet stuff
                if(MutatorOwner != None && MutatorOwner.RepInfo != None && MutatorOwner.RepInfo.bEnableEnhancedNetCode)
                {
                    //TODO make PawnCollisionCopy work with actors
                    //MutatorOwner.SpawnCollisionCopy(n);
                }

                if(!bHookedNodes)
                {
                    NotifyUpdateLinkStateHook = ONSPowerNode(n).UpdateLinkState;

                    // Hook the nodes NotifyUpdateLinks delegate
                    ONSPowerNode(n).UpdateLinkState = UpdateLinkStateHook;
                }


				// Give the node an event name if it doesn't already have one
				if (ONSPowerNode(n).DestroyedEventName == '')
					ONSPowerNode(n).DestroyedEventName = 'UTComp_ONSNodeDestroyed';

				for (i=0; i<IteratedNames.Length; i++)
				{
					if (IteratedNames[i] == ONSPowerCore(n).DestroyedEventName)
					{
						bContinue = True;
						break;
					}
				}

				if (bContinue)
				{
					bContinue = False;
					continue;
				}


				// If the code reaches this point then a new DestroyedEventName has been found, add the current name to the list and spawn a trigger hook
				IteratedNames[IteratedNames.Length] = ONSPowerCore(n).DestroyedEventName;

				//NodeMonitors[NodeMonitors.Length] = Spawn(Class'ONSPlusTriggerHook');
				NodeMonitors[NodeMonitors.Length] = Spawn(Class'UTComp_ONSTriggerHook');
				NodeMonitors[NodeMonitors.Length-1].Master = Self;
				NodeMonitors[NodeMonitors.Length-1].Tag = ONSPowerCore(n).DestroyedEventName;
			}
            else if(ONSPowerCore(n) != none)
            {
                // setup power core score (snarf)
                ONSPowerCore(n).Score = MutatorOwner.RepInfo.PowerCoreScore;
            }
		}

        bHookedNodes=true;
	}

	// Setup the vehicle factory monitors
	//if (MutatorOwner.bAllowEnhancedRadar)
	if (true)
	{
		// ONSVehicleFactory is bStatic=False (const), so DynamicActors finds every one, in the same order
		foreach DynamicActors(Class'ONSVehicleFactory', VF)
		{
			if (VF.Event == '')
				//VF.Event = 'ONSPlusVehicleSpawned';
				VF.Event = 'UTComp_ONSVehicleSpawned';

			for (j=0; j<VFIteratedNames.Length; j++)
			{
				if (VFIteratedNames[j] == VF.Event)
				{
					bContinue = True;
					break;
				}
			}

			if (bContinue)
			{
				bContinue = False;
				continue;
			}

			// If the code reaches this point then a new Event (for vehiclespawns) has been found, add the current name to the list and spawn a trigger hook
			VFIteratedNames[VFIteratedNames.Length] = VF.Event;

			//VehicleSpawnMonitors[VehicleSpawnMonitors.Length] = Spawn(Class'ONSPlusTriggerHook');
			VehicleSpawnMonitors[VehicleSpawnMonitors.Length] = Spawn(Class'UTComp_ONSTriggerHook');
			//VehicleSpawnMonitors[VehicleSpawnMonitors.Length-1].GRIMaster = ONSPlusGameReplicationInfo(level.game.GameReplicationInfo);
			VehicleSpawnMonitors[VehicleSpawnMonitors.Length-1].GRIMaster = level.game.GameReplicationInfo;
			VehicleSpawnMonitors[VehicleSpawnMonitors.Length-1].Tag = VF.Event;
		}
	}
	if (bDebugRules) log("Finished OPInitialise",'WSUTComp_ONSGameRules_OPInitialise');
}

// snarf attempt to fix the after round shenanigans
// Removed as custom score getting refactored and this should never be needed. 03/2023 Pooty
/*
function bool CheckScore(PlayerReplicationInfo Scorer)
{
    local PlayerController PC;
    local Controller C;
    local ONSOnslaughtGame ONS;
    local int deadCore;
    //local bool retval;

    if (bEnableEndRoundCheckScore) {

			Global.timer(); //clears all timers
			
	    deadCore = -1;
	    ONS = ONSOnslaughtGame(Level.Game);
	    if(ONS != none && ONS.PowerCores[ONS.FinalCore[0]].Health <= 0)
	        deadCore = 0;
	    else if(ONS != none && ONS.PowerCores[ONS.FinalCore[1]].Health <= 0)
	        deadCore = 1;

	        //round has ended
	    if(deadCore >= 0)
	    {
	        if(Level != None)
	            C = Level.ControllerList;

	// lots of checking on C since there's been a few crashes when someone leaves
	// maybe this catches it.
	        while(C != None)
	        {
	            if(C != None) PC = PlayerController(C);
	            if (PC != None) PC.ClientSetBehindView(true);
	            if (PC != None) PC.ClientSetViewTarget(ONS.PowerCores[ONS.FinalCore[deadCore]]);
	            if (PC != None) PC.SetViewTarget(ONS.PowerCores[ONS.FinalCore[deadCore]]);
	            if (PC != None) PC.ClientRoundEnded();
	            

	            if(C != None) C.RoundHasEnded();  // We know round has ended just set client views commented out. 03/2023 pooty

	            if(C != None) C = C.NextController;
	        } // while
	        if (bDebugRules) log("Finished Resetting ClientViews",'WSUTComp_ONSGameRules_CheckScore');
	    } // dead core
	  }  // end bEnableEndRoundCheckScore

// Moved here to match other gamerules. other examples always show this at the end 03/2023 pooty
 if ( NextGameRules != None )
        return NextGameRules.CheckScore(Scorer);

    return false;
}

*/

// Initialise the vehicle spawn list for a certain player
//function InitialiseVehicleSpawnList(ONSPlusPlayerReplicationInfo NewPlayer)
function InitialiseVehicleSpawnList(UTComp_ONSPlayerReplicationInfo NewPlayer)
{
	local int i;

	for (i=0; i<VehicleSpawnMonitors.Length; i++)
		VehicleSpawnMonitors[i].InitialiseVehicleSpawnList(NewPlayer);
}

// Called from the node's DisableObjective (CoreStage 1, before PowerCoreDestroyed clears Scorers).
// Pays the isolate bonus: counts every severed team node, as before (the old PreIsolated was always 0).
function PowerNodeDestroyed(ONSPowerNode Node)
{
	local ONSOnslaughtGame ONS;
	local ONSPowerCore P;
	local int IsolatedNum, i;
	local float NodeScore, Factor;

	ONS = ONSOnslaughtGame(Level.Game);
	ONS.UpdateSeveredLinks(); // sever what this node cut off, so the count sees it

	NotifyUpdateLinkStateHook(Node); // same forward the old UpdateLinkStateHook call did first

	if (OPGRI == none && Level.Game.GameReplicationInfo != none)
		OPGRI = Level.Game.GameReplicationInfo; // NetDamage gates on OPGRI

	// PowerCores = every ONSPowerCore in NavigationPointList (ONSOnslaughtGame.InitGame), fixed (bNoDelete)
	for (i=0; i<ONS.PowerCores.Length; i++)
	{
		P = ONS.PowerCores[i];
		if (P.bSevered && P.DefenderTeamIndex < 2 && ONSPowerNode(P) != none)
			IsolatedNum++;
	}

	if (IsolatedNum > 0)
	{
		NodeScore = float(Node.Score);
		Factor = IsolateBonusPctPerNode * IsolatedNum * 0.01;
		for (i=0; i<Node.Scorers.Length; i++)
			if (Node.Scorers[i].C != none)
				Node.Scorers[i].C.PlayerReplicationInfo.Score += NodeScore * Node.Scorers[i].Pct * Factor;
	}
}

function UpdateLinkStateHook(ONSPowerCore Node)
{
	NotifyUpdateLinkStateHook(Node);
}

function int NetDamage(int OriginalDamage, int Damage, pawn injured, pawn instigatedBy, vector HitLocation, out vector Momentum, class<DamageType> DamageType)
{
	local int CurDamage, ptsDamage;
	local Vehicle V;
	local UTComp_ONSPlayerReplicationInfo ONSPRI;

	CurDamage = Damage;
    if ( NextGameRules != None )
		CurDamage = NextGameRules.NetDamage( OriginalDamage,Damage,injured,instigatedBy,HitLocation,Momentum,DamageType );

	// Damage bonus for hurting a manned vehicle. Cheap tests first: IsVehicleEmpty is a script call.
	V = Vehicle(injured);
	if (V == None || CurDamage <= 0 || instigatedBy == None || instigatedBy == injured
		|| DamageType == Class'DamTypeLinkShaft' || instigatedBy.Controller == none)
		return CurDamage;

	ONSPRI = UTComp_ONSPlayerReplicationInfo(instigatedBy.Controller.PlayerReplicationInfo);
	if (ONSPRI == none || V.IsVehicleEmpty())
		return CurDamage;

	if (OPGRI == none && PlayerController(instigatedBy.Controller) != none && PlayerController(instigatedBy.Controller).GameReplicationInfo != none)
		OPGRI = PlayerController(instigatedBy.Controller).GameReplicationInfo;

	if (OPGRI != none)
	{
        ptsDamage = Min(curDamage, V.Health);
		if (V.Team != ONSPRI.TeamID)
        {
			ONSPRI.AddVehicleDamageBonus(float(ptsDamage) / float(MutatorOwner.RepInfo.VehicleDamagePoints));
        }
		else
        {
			ONSPRI.AddVehicleDamageBonus(-1.0 * float(ptsDamage) / float(MutatorOwner.RepInfo.VehicleDamagePoints));
        }
	}

	return CurDamage;
}

function NavigationPoint FindPlayerStart(Controller Player, optional byte InTeam, optional string incomingName)
{
	local array<NavigationPoint> PointList;

	if (MutatorOwner == none || Player == none || AIController(Player) != none)
		return Super.FindPlayerStart(Player, InTeam, incomingName);

	// HACK HACK HACK HACK HACK HACK HACK MUAHAHAHAHAH! (I'm overriding the FindPlayerStart function)
	if (ONSOnslaughtGame(level.game) != none && Player.PlayerReplicationInfo != none && UTComp_ONSPlayerReplicationInfo(Player.PlayerReplicationInfo) != none
		&& !UTComp_ONSPlayerReplicationInfo(Player.PlayerReplicationInfo).bLookingForStart)
	{
		PointList = UTComp_ONSPlayerReplicationInfo(Player.PlayerReplicationInfo).ONSPlusFindPlayerStart(True);

		if (PointList.Length > 0 && PointList[0] != none)
			return PointList[0];
	}


	return Super.FindPlayerStart(Player, InTeam, incomingName);
}

/*
function GetServerDetails(out GameInfo.ServerResponseLine ServerState)
{
}
*/

defaultproperties
{
    // DamageScoreQuota=100.0
    IsolateBonusPctPerNode=20.0
    
    bDebugRules=False
}
Class UTComp_ONSTriggerHook extends Actor;

// This class is used to hook two types of events, nodes getting isolated and vehiclefactories spawning vehicles (it works quite well too)
//var ONSPlusScoreRules Master;
var UTComp_ONSGameRules Master;
//var ONSPlusGameReplicationInfo GRIMaster;
var GameReplicationInfo GRIMaster;

var array<ONSVehicleFactory> HookedFactoryList;
var array<ONSPowerCore> HookedFactoryCores; // node owning HookedFactoryList[i], found once per factory

function Trigger(Actor Other, Pawn EventInstigator)
{
	local int i, FactoryListNum;
	local ONSVehicleFactory Factory;
	local UTComp_ONSPlayerReplicationInfo PRI;

	if (Master != none)
	{
		// Moved this part of if statement here to prevent possible bugs
		if (ONSPowerNode(Other) != none)
			Master.PowerNodeDestroyed(ONSPowerNode(Other));
	}
	else if (ONSVehicleFactory(Other) != none && ONSVehicle(EventInstigator) != none)
	{
		Factory = ONSVehicleFactory(Other);

		// Update our own list (we keep a list here for new players, the PRI will maintain the ENTIRE list for that player)
		for (FactoryListNum=0; FactoryListNum<HookedFactoryList.Length; FactoryListNum++)
			if (HookedFactoryList[FactoryListNum] == Factory)
				break;

		if (FactoryListNum == HookedFactoryList.Length)
		{
			HookedFactoryList[FactoryListNum] = Factory;
			HookedFactoryCores[FactoryListNum] = FindOwningCore(Factory);
		}

		// When this actor is initially spawned the GameInfo will not have spawned the GameReplicationInfo yet, so see if GRIMaster can be set yet
		//if (GRIMaster == none && Level.GRI != none && ONSPlusGameReplicationInfo(Level.GRI) != none)
		if (GRIMaster == none && Level.GRI != none)
			GRIMaster = Level.GRI;

		// We have received a spawn notification from a vehicle factory, pass the radar information for this vehicle on to players on the relevant team
		if (GRIMaster != none)
		{
			for (i=0; i<GRIMaster.PRIArray.Length; i++)
			{
				PRI = UTComp_ONSPlayerReplicationInfo(GRIMaster.PRIArray[i]);
				if (PRI != none && PRI.Team != none && PRI.Team.TeamIndex == Factory.TeamNum)
					PRI.UpdateFactoryList(Factory, HookedFactoryCores[FactoryListNum]);
			}
		}
	}
}

// The node whose CloseActors holds Factory. PowerCores is in NavigationPointList order
// (ONSOnslaughtGame.InitGame), so this is the same node a NavigationPointList walk finds first.
function ONSPowerCore FindOwningCore(ONSVehicleFactory Factory)
{
	local ONSOnslaughtGame ONS;
	local ONSPowerCore Core;
	local int i, j;

	ONS = ONSOnslaughtGame(Level.Game);
	if (ONS == none)
		return none;

	for (i=0; i<ONS.PowerCores.Length; i++)
	{
		Core = ONS.PowerCores[i];
		for (j=0; j<Core.CloseActors.Length; j++)
			if (Core.CloseActors[j] == Factory)
				return Core;
	}

	return none;
}

// Initialise this objects vehicle spawn list for a certain player
//function InitialiseVehicleSpawnList(ONSPlusPlayerReplicationInfo NewPlayer)
function InitialiseVehicleSpawnList(UTComp_ONSPlayerReplicationInfo NewPlayer)
{
	local int i;

	if (NewPlayer.Team == none)
		return;

	for (i=0; i<HookedFactoryList.Length; i++)
    {
		if (HookedFactoryList[i].TeamNum == NewPlayer.Team.TeamIndex)
			NewPlayer.UpdateFactoryList(HookedFactoryList[i], HookedFactoryCores[i]);
    }
}

defaultproperties
{
	bHidden=True
}

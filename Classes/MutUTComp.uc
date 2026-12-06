class MutUTComp extends Mutator
    PerObjectConfig;

// #exec OBJ LOAD FILE="Textures\minimegatex.utx" PACKAGE=WSUTComp
#exec OBJ LOAD FILE="Textures\minimegatex.utx"
#exec OBJ LOAD FILE="Textures\TeamColorTex.utx" PACKAGE=WSUTComp

var config bool bEnableVoting;
var config bool bEnableBrightskinsVoting;
var config bool bEnableHitsoundsVoting;
var config bool bEnableWarmupVoting;
var config bool bEnableTeamOverlayVoting;
var config bool bEnablePowerupsOverlayVoting;
var config bool bEnableMapVoting;
var config bool bEnableGametypeVoting;
var config bool bEnableTimedOvertimeVoting;
var config float VotingPercentRequired;
var config float VotingTimeLimit;

var config bool bEnableDoubleDamage;
var config byte EnableBrightSkinsMode;
var config bool bEnableClanSkins;
var config bool bEnableTeamOverlay;
var config bool bEnablePowerupsOverlay;
var config byte EnableHitSoundsMode;
var config bool bEnableWarmup;
var config float WarmupReadyPercentRequired;
var config bool bShowSpawnsDuringWarmup;
var config bool bEnableWeaponStats;
var config bool bEnablePowerupStats;
var config bool bShowTeamScoresInServerBrowser;

var config byte ServerMaxPlayers;
var config bool bEnableAdvancedVotingOptions;
var config array<string> AlwaysUseThisMutator;

var config bool bEnableAutoDemoRec;
var config string AutoDemoRecMask;
var config byte EnableWarmupWeaponsMode;
var config int WarmupTime;
var config int WarmupHealth;

var config bool bForceMapVoteMatchPrefix;
var config bool bEnableTimedOvertime;
var config int TimedOverTimeLength;
var config int NumGrenadesOnSpawn;

var config bool bShieldFix;
var config bool  bAllowRestartVoteEvenIfMapVotingIsTurnedOff;

var config int MaxMultiDodges;

var config int MinNetSpeed;
var config int MaxNetSpeed;
var config array<string> EndGameSound;

// CTF-related
var config int CapBonus, FlagKillBonus, CoverBonus, SealBonus, GrabBonus, MinimalCapBonus;
var config float BaseReturnBonus, MidReturnBonus, EnemyBaseReturnBonus, CloseSaveReturnBonus;

var config byte CoverMsgType;
var config byte CoverSpreeMsgType;
var config byte SealMsgType;
var config byte SavedMsgType;

var config bool bShowSealRewardConsoleMsg;
var config bool bShowAssistConsoleMsg;

var config int SuicideInterval;

var config int NodeIsolateBonusPct;
var config int VehicleHealScore;
var config int VehicleDamagePoints;
var config bool bDebugLogging;  // config flag to turn on debug logging and/or client messages
var config int PowerCoreScore;
var config int PowerNodeScore;
var config int NodeHealBonusPct;
var config bool bNodeHealBonusForLockedNodes;
var config bool bNodeHealBonusForConstructor;

var config int NewNetUpdateFrequency;
var config float PingTweenTime;
var config bool bSilentAdmin;
var config bool bEnableWhitelist;
var config bool bUseWhitelist;
var config string WhitelistBanMessage;
var config bool bAllowColorWeapons;
var config bool bDamageIndicator;
var config bool bEnableEmoticons;
var config bool bFastWeaponSwitch;
var config bool bKeepMomentumOnLanding;

// warping fix stuff
var config int MaxSavedMoves;
// MOVE-TRIM: past MaxSavedMoves, clients free only their oldest saved moves instead of all of them
var config bool bTrimSavedMoves; // MOVE-TRIM
// MOVE-MERGE: clients also merge on-foot moves in the air and while walking with no input
var config bool bMergeMoves; // MOVE-MERGE
var config float NetMoveDelta;
var config float MaxResponseTime;
var config bool bMoveErrorAccumFix;
var config float MoveErrorAccumFixValue;
var config float SlopeClearance;

var config bool bLimitTaunts;
var config int TauntCount;

var config bool bAllowTeamRadar;
var config bool bAllowTeamRadarMap;
var config float TeamRadarCullDistance;

struct MapVotePair
{
    var string GametypeOptions;
    var string GametypeName;
};

var config array<MapVotePair> VotingGametype;

var config bool bEnableEnhancedNetCode;
var config bool bEnableEnhancedNetCodeVoting;
var config bool bUseDefaultScoreboardColor;
var config float PawnCollisionHistoryLength;
var config bool bLimitLinkBeamTraces;
var config float LinkBeamTraceInterval;
var config bool bSinglePassTimeTravelTrace;
// NATIVE-COPY-TRACE: test rewound cylinder copies with TraceThisActor instead of
// moving them into place with collision on, see TimeTravelTrace
var config bool bNativeCopyTraces; // NATIVE-COPY-TRACE
// PUSH-GRACE: keep a NewNet shot's client fire start when a push its client hadn't seen
// yet explains the gap, see IsReasonableFireStart
var config bool bPushedFireStartGrace; // PUSH-GRACE
// LINK-AIM: the client sends each link beam hit with its own aim, fire start and stamp,
// see NewNet_LinkGun.NewNet_ServerBeamHit
var config bool bClientLinkBeamHits; // LINK-AIM
var config byte VehicleUpdateMode;
var config byte SpectatorUpdateRate;
// SPEC-CAM: per second; how often the server recomputes a spectator's camera, see
// BS_xPlayer.SpectatorCameraInterval. 0 = stock (every tick).
var config byte SpectatorCameraRate; // SPEC-CAM
var config array<string> IgnoredHitSounds;

var config bool bNoTeamBoosting;
var config bool bNoTeamBoostingVehicles;

var config bool bChargedWeaponsNoSpawnProtection;
var config bool bUseUTCompStats;

var config int StartingHealth;
var config int StartingArmor;

var config bool bUseLinkMesh;

var config bool bSpectatorVoiceChat;

// LEAVE-LOGOUT: log a player out when their leave request arrives, see BS_xPlayer.LeaveGameNow
var config bool bInstantLeaveLogout; // LEAVE-LOGOUT

var bool bDemoStarted;
var bool bEnableDoubleDamageVoting;
var bool bWarmupDisabled;
var bool bEndGameSoundPlayed;

var Emoticons EmoteActor;

var UTComp_ServerReplicationInfo RepInfo;
var UTComp_OverlayUpdate OverlayClass;
var UTComp_VotingHandler VotingClass;
var UTComp_Warmup WarmupInfo;
var class<UTComp_Warmup> WarmupClass;
var bool bHasInteraction;

var string origcontroller;
var class<PlayerController> origcclass;

var float StampArray[256];
var int counter; // ticks; a float stopped counting after 2^24 ticks, which froze the stamps
var controller countercontroller;

var string FriendlyVersionPrefix;
var string FriendlyVersionName;
var string FriendlyVersionNumber;

struct PowerupInfoStruct
{
    var xPickupBase PickupBase;
    var int Team;
    var float NextRespawnTime;
    var PlayerReplicationInfo LastTaker;
};

var PowerupInfoStruct PowerupInfo[8];

//==========================
//  Begin Enhanced Netcode stuff
//==========================
var PawnCollisionCopy PCC;

var TimeStamp StampInfo;

var float AverDT;
var float ClientTimeStamp;

var array<float> DeltaHistory;
var bool bEnhancedNetCodeEnabledAtStartOfMap;

var FakeProjectileManager FPM;

const AVERDT_SEND_PERIOD = 4.00;
var float LastReplicatedAverDT;

// PUSH-GRACE, see IsReasonableFireStart. The slack covers the server's correction
// throttle (180/NetSpeed s), the tick before the correction is sent and a client frame.
// The cap bounds how far from the server's eye a claimed fire start may be.
const PUSH_GRACE_SLACK = 0.05; // PUSH-GRACE
const PUSH_GRACE_MAX = 160.0;  // PUSH-GRACE

// newnet 
var class<weapon> WeaponClasses[13];
var string WeaponClassNames[13];

//utcomp
var class<weapon> WeaponClassesUTComp[13];
var string WeaponClassNamesUTComp[13];

var class<Weapon> ReplacedWeaponClasses[13];

var class<WeaponPickup> ReplacedWeaponPickupClasses[13];

//newnet
var class<WeaponPickup> WeaponPickupClasses[13];
var string WeaponPickupClassNames[13];

//utcomp
var class<WeaponPickup> WeaponPickupClassesUTComp[13];
var string WeaponPickupClassNamesUTComp[13];

var bool bDefaultWeaponsChanged;
//==========================
//  End Enhanced Netcode stuff
//==========================

var UTComp_ONSGameRules ONSGameRules;
var UTComp_Whitelist Whitelist;

var string OriginalStatsClass;

// Spectator voice chat: spectators who log in wait this long before joining Public. In DM the
// client runs its own auto-join, which fails for spectators; ServerSpeak() toggles, so the
// talk channel must be set after that request lands.
const SPECVOICE_JOIN_DELAY = 3.0;

struct SpecVoicePending
{
    var BS_xPlayer PC;
    var float JoinTime;
};

var int SpecVoiceNextID; // every PlayerID below this has already been looked at
var array<SpecVoicePending> SpecVoiceQueue;
var bool bSpecVoiceMasksFixed;

var config bool bDisableCameraShake;
var config bool bAllowTerrainDodge;

function PreBeginPlay()
{
    bEnhancedNetCodeEnabledAtStartOfMap = bEnableEnhancedNetCode;
    log("MutUTComp Debug="$bDebugLogging);
    if (bDebugLogging) log("Starting PreBeginPlay...",'MutUTComp');
    
    ReplacePawnAndPC();
    SetupVoting();
    SetupColoredDeathMessages();
    StaticSaveConfig();
    SetupFlags();
    SetupPowerupInfo();
    SetupWhitelist();
    SetupEmoticons();
    SetupInstagib();
    InitStatsOverride();

    super.PreBeginPlay();
    if (bDebugLogging) log("Finished PreBeginPlay...",'MutUTComp');
}

function SetupInstagib()
{
    local MutInstagib instagib;

    foreach DynamicActors(class'MutInstagib', instagib)
        break;

    if(instagib == None)
        return;

    if(bEnableEnhancedNetCode)
    {
        instagib.default.WeaponName='NewNet_SuperShockRifle';
        instagib.default.WeaponString="WSUTComp.NewNet_SuperShockRifle";
        instagib.default.DefaultWeaponName="WSUTComp.NewNet_SuperShockRifle";
        instagib.WeaponName='NewNet_SuperShockRifle';
        instagib.WeaponString="WSUTComp.NewNet_SuperShockRifle";
        instagib.DefaultWeaponName="WSUTComp.NewNet_SuperShockRifle";
    }
    else
    {
        instagib.default.WeaponName='UTComp_SuperShockRifle';
        instagib.default.WeaponString="WSUTComp.UTComp_SuperShockRifle";
        instagib.default.DefaultWeaponName="WSUTComp.UTComp_SuperShockRifle";
        instagib.WeaponName='UTComp_SuperShockRifle';
        instagib.WeaponString="WSUTComp.UTComp_SuperShockRifle";
        instagib.DefaultWeaponName="WSUTComp.UTComp_SuperShockRifle";
    }
}

function SetupEmoticons()
{
    if(bEnableEmoticons)
    {
        log("spawning emote actor");
        EmoteActor = spawn(class'Emoticons', self);
    }
}

function SetupPowerupInfo()
{
    local xPickupBase pickupBase;
    local int i;
    local byte shieldPickupCount;
    local byte uDamagePickupCount;
    local byte kegPickupCount;
    local bool forceTeam; // Force finding a team if there's 2 powerups of the same type.

    foreach AllActors(class'xPickupBase', pickupBase)
    {

        if (pickupBase.PowerUp == class'XPickups.SuperShieldPack' || pickupBase.PowerUp == class'XPickups.SuperHealthPack' || pickupBase.PowerUp == class'XPickups.UDamagePack')
        {
            PowerupInfo[i].PickupBase = pickupBase;

            if (pickupBase.myPickUp != None)
                PowerupInfo[i].NextRespawnTime = pickupBase.myPickUp.GetRespawnTime() + pickupBase.myPickup.RespawnEffectTime + Level.GRI.ElapsedTime;

            if (pickupBase.PowerUp == class'XPickups.SuperShieldPack')
                shieldPickupCount++;
            else if (pickupBase.PowerUp == class'XPickups.SuperHealthPack')
                kegPickupCount++;
            else if (pickupBase.PowerUp == class'XPickups.UDamagePack')
                uDamagePickupCount++;

            i++;

            if (i == 8)
            break;
        }
    }

    for (i = 0; i < 8; i++)
    {
        if (PowerupInfo[i].PickupBase == None)
            break;

        forceTeam = false;

        if (PowerupInfo[i].PickupBase.PowerUp == class'XPickups.SuperShieldPack' && shieldPickupCount == 2)
            forceTeam = true;
        else if (PowerupInfo[i].PickupBase.PowerUp == class'XPickups.SuperHealthPack' && kegPickupCount == 2)
            forceTeam = true;
        else if (PowerupInfo[i].PickUpBase.PowerUp == class'XPickups.UDamagePack' && uDamagePickupCount == 2)
            forceTeam = true;

        PowerupInfo[i].Team = GetTeamNum(PowerupInfo[i].PickupBase, forceTeam);
    }

}

function LogPickup(Pawn other, Pickup item)
{
    local int i;

    for (i = 0; i < 8; i++)
    {
        if (PowerupInfo[i].PickupBase == None)
            break;

        if (PowerupInfo[i].PickupBase.myPickup == item)
        {
            PowerupInfo[i].NextRespawnTime = item.GetRespawnTime() - item.RespawnEffectTime + Level.GRI.ElapsedTime;
            PowerupInfo[i].LastTaker = other.PlayerReplicationInfo;
        }
    }

    if (i > 0)
    {
        SortPowerupInfo(0, i - 1);
    }
}

function SortPowerupInfo(int low, int high)
{
  //  low is the lower index, high is the upper index
  //  of the region of array a that is to be sorted
  local Int i, j;
  local float x;
  Local PowerupInfoStruct Temp;

  i = Low;
  j = High;
  x = PowerupInfo[(Low + High) / 2].NextRespawnTime;

  //  partition
  do
  {
   while (PowerupInfo[i].NextRespawnTime < x)
      i += 1;
    while ((PowerupInfo[j].NextRespawnTime > x) && (x > 0))
     j -= 1;

    if (i <= j)
    {
     // swap array elements, inlined
     Temp = PowerupInfo[i];
      PowerupInfo[i] = PowerupInfo[j];
      PowerupInfo[j] = Temp;
      i += 1;
      j -= 1;
    }
  } until (i > j);

  //  recursion
  if (low < j)
    SortPowerupInfo(low, j);
  if (i < high)
    SortPowerupInfo(i, high);
}

function int GetTeamNum(Actor a, bool forceTeam)
{
    local string locationName;
    local Volume V;
    local Volume Best;
    local CTFBase FlagBase;
    local CTFBase RedFlagBase;
    local CTFBase BlueFlagBase;

    locationName = a.Region.Zone.LocationName;

    if (Instr(Caps(locationName), "RED" ) != -1)
        return 0;

    if (Instr(Caps(locationName), "BLUE" ) != -1)
        return 1;

    // For example the 100 in Citadel, we need to find in what volume it is.
    foreach AllActors( class'Volume', V )
    {
        if( V.LocationName == "" || V.LocationName == class'Volume'.default.LocationName)
            continue;

        if( (Best != None) && (V.LocationPriority <= Best.LocationPriority) )
            continue;

        if( V.Encompasses(a) )
            Best = V;
    }

    if (Best != None)
    {
        Log("BestName"@a@Best.LocationName);
        if (Instr(Caps(Best.LocationName), "RED" ) != -1)
            return 0;
        if (Instr(Caps(Best.LocationName), "BLUE" ) != -1)
            return 1;
    }

    if (forceTeam && Level.Game.IsA('xCTFGame'))
    {
        // Well we will look at the distance from the flag base...


        ForEach DynamicActors(class 'CTFBase', FlagBase)
        {
            if (FlagBase.DefenderTeamIndex == 0)
                RedFlagBase = flagBase;
            else
                BlueFlagBase = flagBase;
        }

        if (RedFlagBase != None && BlueFlagBase != None)
        {
            if (VSize(a.Location - RedFlagBase.Location) < VSize(a.Location - BlueFlagBase.Location))
                return 0;
            else
                return 1;
        }
    }

    return 255;
}

/* Change the flags the the UTComp one so we can track caps and assists. */
function SetupFlags()
{
    local CTFBase FlagBase;

    if (!Level.Game.IsA('xCTFGame'))
        return;

    ForEach DynamicActors(class 'CTFBase', FlagBase)
    {
        if (FlagBase.DefenderTeamIndex == 0)
            FlagBase.FlagType = class'UTComp_xRedFlag';
        else
            FlagBase.FlagType = class'UTComp_xBlueFlag';
    }
}

function SetupColoredDeathMessages()
{
    if(Level.Game.DeathMessageClass==class'xGame.xDeathMessage')
        Level.Game.DeathMessageClass=class'UTComp_xDeathMessage';
    else if(Level.Game.DeathMessageClass==Class'SkaarjPack.InvasionDeathMessage')
        Level.Game.DeathMessageClass=class'UTComp_InvasionDeathMessage';
}


function SetupWhitelist()
{
    if(Role == Role_Authority)
    {
        if (Whitelist == none) {
            Whitelist = new(none, "Whitelist") class'UTComp_Whitelist';
            Whitelist.StaticSaveConfig();
        }
    }
}

function ModifyPlayer(Pawn Other)
{
    local inventory inv;
    local int i;

    if(xPawn(other) != None)
    {
        other.Health = StartingHealth;
        other.ShieldStrength = 0;
        other.AddShieldStrength(StartingArmor);
    }

    //Give all weps if its warmup
    if(WarmupInfo!=None && !Level.Game.IsA('UTComp_ClanArena')&& (WarmupInfo.bInWarmup==True || WarmupInfo.bGivePlayerWeaponHack ))
    {
        switch(EnableWarmupWeaponsMode)
        {
        case 0: break;

        case 3:
            Other.CreateInventory("Onslaught.ONSGrenadeLauncher");
            Other.CreateInventory("Onslaught.ONSAVRiL");
            Other.CreateInventory("Onslaught.ONSMineLayer");
        case 2:
            Other.CreateInventory("XWeapons.SniperRifle");
            Other.CreateInventory("XWeapons.RocketLauncher");
            Other.CreateInventory("XWeapons.FlakCannon");
            Other.CreateInventory("XWeapons.MiniGun");
            Other.CreateInventory("XWeapons.LinkGun");
            Other.CreateInventory("XWeapons.ShockRifle");
            Other.CreateInventory("XWeapons.BioRifle");
            Other.CreateInventory("XWeapons.AssaultRifle");
            Other.CreateInventory("XWeapons.ShieldGun");
            break;

        case 1:
            if(!WarmupInfo.bWeaponsChecked)
                WarmupInfo.FindWhatWeaponsToGive();
            for(i=0; i<WarmupInfo.sWeaponsToGive.Length; i++)
                Other.CreateInventory(WarmupInfo.sWeaponsToGive[i]);
        }

        for(Inv=Other.Inventory; Inv!=None; Inv=Inv.Inventory)
	        if(Weapon(Inv)!=None)
	        {
                Weapon(Inv).SuperMaxOutAmmo();
	            Weapon(Inv).Loaded();
	        }
	    if (WarmupHealth!=0)
            Other.Health=WarmupHealth;
        else
            Other.Health=199;
    }

    if(bEnhancedNetCodeEnabledAtStartOfMap)
    {
        SpawnCollisionCopy(Other);
        RemoveOldPawns();
    }

    if (UTComp_xPawn(Other) != none) {
        UTComp_xPawn(Other).MultiDodgesRemaining = RepInfo.MaxMultiDodges;
    }

    Super.ModifyPlayer(Other);

    if (ONSOnslaughtGame(Level.Game) != none && Other != none && Other.PlayerReplicationInfo != none && UTComp_ONSPlayerReplicationInfo(Other.PlayerReplicationInfo) != none)
	{
		if (UTComp_ONSPlayerReplicationInfo(Other.PlayerReplicationInfo).MutatorOwner == none)
			UTComp_ONSPlayerReplicationInfo(Other.PlayerReplicationInfo).MutatorOwner = self;

		if (!UTComp_ONSPlayerReplicationInfo(Other.PlayerReplicationInfo).bInitializedVSpawnList
			|| UTComp_ONSPlayerReplicationInfo(Other.PlayerReplicationInfo).LastInitialiseTeam != Other.GetTeamNum())
		{
            if(ONSGameRules != None)
            {
                ONSGameRules.InitialiseVehicleSpawnList(UTComp_ONSPlayerReplicationInfo(Other.PlayerReplicationInfo));
            }
			UTComp_ONSPlayerReplicationInfo(Other.PlayerReplicationInfo).bInitializedVSpawnList = True;
			UTComp_ONSPlayerReplicationInfo(Other.PlayerReplicationInfo).LastInitialiseTeam = Other.GetTeamNum();
		}
    }
}


/*
function DriverEnteredVehicle(Vehicle V, Pawn P)
{
	SpawnCollisionCopy(V);

    if( NextMutator != none )
		NextMutator.DriverEnteredVehicle(V, P);
}
*/

function DriverEnteredVehicle(Vehicle V, Pawn P)
{
    local PawnCollisionCopy C;
    if(RepInfo != none && RepInfo.bEnableEnhancedNetCode)
    {
        C = PCC;
        while(C != None)
        {
            if(C.CopiedPawn == P)
            {
                C.SetPawn(V);
                break;
            }
            C = C.Next;
        }
    }

    if( NextMutator != none )
		NextMutator.DriverEnteredVehicle(V, P);
}

function DriverLeftVehicle(Vehicle V, Pawn P)
{
    local PawnCollisionCopy C;

    if(RepInfo != None && RepInfo.bEnableEnhancedNetCode)
    {
        C = PCC;
        while(C != None)
        {
            if(C.CopiedPawn == V)
            {
                C.SetPawn(P);
                break;
            }
            C = C.Next;
        }
    }

    if( NextMutator != none )
		NextMutator.DriverLeftVehicle(V, P);
}

function SpawnCollisionCopy(Pawn Other)
{

    if(PCC==None)
    {
        PCC = Spawn(class'PawnCollisionCopy');
        PCC.SetPawn(Other);
    }
    else
        PCC.AddPawnToList(Other);

}

function RemoveOldPawns()
{
    PCC = PCC.RemoveOldPawns();
}

function ListPawns()
{
    local PawnCollisionCopy PCC2;
    for(PCC2=PCC; PCC2!=None; PCC2=PCC2.Next)
       PCC2.Identify();
}

// Lag compensation for the NewNet weapons. Rewinds every collision copy except
// the shooter's (traces ignore it) to Delta seconds ago. Moving a copy into place
// with collision on is left to TimeTravelTrace, for only the copies a trace can reach.
function TimeTravelCopies(float Delta, Pawn Shooter)
{
    local PawnCollisionCopy C;

    for(C = PCC; C != None; C = C.Next)
        if(C.CopiedPawn != Shooter)
            C.TimeTravelPawn(Delta);
}

function UnTimeTravelCopies()
{
    local PawnCollisionCopy C;

    for(C = PCC; C != None; C = C.Next)
        C.TurnOffCollision();
}

// Returns the first rewound copy (other than the shooter's) in front of anything
// that isn't lag compensated, otherwise whatever stopped the trace.
function Actor TimeTravelTrace(Actor Tracer, Pawn Shooter, out vector HitLocation, out vector HitNormal, vector End, vector Start)
{
    local PawnCollisionCopy C, HitCopy;
    local Actor Other;
    local vector Dir, NewEnd, CopyHitLocation, CopyHitNormal;
    local float DirSizeSq;
    local bool bCopyInHash;    // NATIVE-COPY-TRACE
    local vector BestNormal;   // NATIVE-COPY-TRACE

    // NATIVE-COPY-TRACE: cylinder copies (players on foot) are never moved or given
    // collision. After the usual passes find where the shot stops, each rewound one is
    // tested with TraceThisActor up to that point, and the nearest hit wins. Mesh
    // copies (vehicles) still go through placement and the TraceActors passes.
    if(bNativeCopyTraces)                                                           // NATIVE-COPY-TRACE
    {                                                                               // NATIVE-COPY-TRACE
        Dir = End - Start;                                                          // NATIVE-COPY-TRACE
        DirSizeSq = Dir dot Dir;                                                    // NATIVE-COPY-TRACE
        for(C = PCC; C != None; C = C.Next)                                         // NATIVE-COPY-TRACE
        {                                                                           // NATIVE-COPY-TRACE
            if(C.bPendingPlace && !C.bNativeTrace)                                  // NATIVE-COPY-TRACE
                C.PlaceNear(Start, Dir, DirSizeSq);                                 // NATIVE-COPY-TRACE
            if(C.bCollideActors)                                                    // NATIVE-COPY-TRACE
                bCopyInHash = true;                                                 // NATIVE-COPY-TRACE
        }                                                                           // NATIVE-COPY-TRACE
                                                                                    // NATIVE-COPY-TRACE
        // Where the shot stops, against anything including placed mesh copies     // NATIVE-COPY-TRACE
        HitLocation = vect(0,0,0);                                                  // NATIVE-COPY-TRACE
        HitNormal = vect(0,0,0);                                                    // NATIVE-COPY-TRACE
        if(bSinglePassTimeTravelTrace)                                              // NATIVE-COPY-TRACE
        {                                                                           // NATIVE-COPY-TRACE
            foreach Tracer.TraceActors(class'Actor', Other, HitLocation, HitNormal, End, Start) // NATIVE-COPY-TRACE
            {                                                                       // NATIVE-COPY-TRACE
                C = PawnCollisionCopy(Other);                                       // NATIVE-COPY-TRACE
                if(C != None)                                                       // NATIVE-COPY-TRACE
                {                                                                   // NATIVE-COPY-TRACE
                    if(C.CopiedPawn != None && C.CopiedPawn != Shooter)             // NATIVE-COPY-TRACE
                        break;                                                      // NATIVE-COPY-TRACE
                }                                                                   // NATIVE-COPY-TRACE
                else if(Other.bWorldGeometry || ((Other.bBlockActors || Other.bProjTarget) && !IsPredicted(Other))) // NATIVE-COPY-TRACE
                    break;                                                          // NATIVE-COPY-TRACE
                Other = None;                                                       // NATIVE-COPY-TRACE
            }                                                                       // NATIVE-COPY-TRACE
        }                                                                           // NATIVE-COPY-TRACE
        else                                                                        // NATIVE-COPY-TRACE
        {                                                                           // NATIVE-COPY-TRACE
            foreach Tracer.TraceActors(class'Actor', Other, HitLocation, HitNormal, End, Start) // NATIVE-COPY-TRACE
            {                                                                       // NATIVE-COPY-TRACE
                if(Other.bWorldGeometry || ((Other.bBlockActors || Other.bProjTarget) && !IsPredicted(Other))) // NATIVE-COPY-TRACE
                    break;                                                          // NATIVE-COPY-TRACE
                Other = None;                                                       // NATIVE-COPY-TRACE
            }                                                                       // NATIVE-COPY-TRACE
            // Only placed mesh copies can be in the collision hash                 // NATIVE-COPY-TRACE
            if(bCopyInHash)                                                         // NATIVE-COPY-TRACE
            {                                                                       // NATIVE-COPY-TRACE
                if(Other != None)                                                   // NATIVE-COPY-TRACE
                    NewEnd = HitLocation;                                           // NATIVE-COPY-TRACE
                else                                                                // NATIVE-COPY-TRACE
                    NewEnd = End;                                                   // NATIVE-COPY-TRACE
                // Class-filtered: C can be stale or None, so check it              // NATIVE-COPY-TRACE
                foreach Tracer.TraceActors(class'PawnCollisionCopy', C, CopyHitLocation, CopyHitNormal, NewEnd, Start) // NATIVE-COPY-TRACE
                {                                                                   // NATIVE-COPY-TRACE
                    if(C != None && C.CopiedPawn != None && C.CopiedPawn != Shooter) // NATIVE-COPY-TRACE
                    {                                                               // NATIVE-COPY-TRACE
                        Other = C;                                                  // NATIVE-COPY-TRACE
                        HitLocation = CopyHitLocation;                              // NATIVE-COPY-TRACE
                        HitNormal = CopyHitNormal;                                  // NATIVE-COPY-TRACE
                        break;                                                      // NATIVE-COPY-TRACE
                    }                                                               // NATIVE-COPY-TRACE
                }                                                                   // NATIVE-COPY-TRACE
            }                                                                       // NATIVE-COPY-TRACE
        }                                                                           // NATIVE-COPY-TRACE
                                                                                    // NATIVE-COPY-TRACE
        // Rewound cylinder copies in front of that. Each hit shortens the line,    // NATIVE-COPY-TRACE
        // so the last one found is the nearest.                                    // NATIVE-COPY-TRACE
        if(Other != None)                                                           // NATIVE-COPY-TRACE
            NewEnd = HitLocation;                                                   // NATIVE-COPY-TRACE
        else                                                                        // NATIVE-COPY-TRACE
            NewEnd = End;                                                           // NATIVE-COPY-TRACE
        for(C = PCC; C != None; C = C.Next)                                         // NATIVE-COPY-TRACE
            if(C.bPendingPlace && C.bNativeTrace && C.CopiedPawn != None && C.CopiedPawn != Shooter // NATIVE-COPY-TRACE
                && C.NativeTrace(CopyHitLocation, CopyHitNormal, Start, NewEnd))    // NATIVE-COPY-TRACE
            {                                                                       // NATIVE-COPY-TRACE
                HitCopy = C;                                                        // NATIVE-COPY-TRACE
                NewEnd = CopyHitLocation;                                           // NATIVE-COPY-TRACE
                BestNormal = CopyHitNormal;                                         // NATIVE-COPY-TRACE
            }                                                                       // NATIVE-COPY-TRACE
        if(HitCopy == None)                                                         // NATIVE-COPY-TRACE
            return Other;                                                           // NATIVE-COPY-TRACE
        // Callers map the hit onto the real pawn with CopiedPawn.Location -        // NATIVE-COPY-TRACE
        // Location, so move just this copy there. Collision stays off, which makes // NATIVE-COPY-TRACE
        // the move skip the hash and the encroachment check.                       // NATIVE-COPY-TRACE
        HitCopy.SetLocation(HitCopy.PendingLocation);                               // NATIVE-COPY-TRACE
        HitLocation = NewEnd;                                                       // NATIVE-COPY-TRACE
        HitNormal = BestNormal;                                                     // NATIVE-COPY-TRACE
        return HitCopy;                                                             // NATIVE-COPY-TRACE
    }                                                                               // NATIVE-COPY-TRACE

    // Place only the rewound copies this trace can reach
    Dir = End - Start;
    DirSizeSq = Dir dot Dir;
    for(C = PCC; C != None; C = C.Next)
        if(C.bPendingPlace)
            C.PlaceNear(Start, Dir, DirSizeSq);

    HitLocation = vect(0,0,0);
    HitNormal = vect(0,0,0);

    if(bSinglePassTimeTravelTrace)
    {
        // Hits come back nearest first, so the first copy in front of anything
        // that stops the shot is the one a second trace would have found
        foreach Tracer.TraceActors(class'Actor', Other, HitLocation, HitNormal, End, Start)
        {
            C = PawnCollisionCopy(Other);
            if(C != None)
            {
                if(C.CopiedPawn != None && C.CopiedPawn != Shooter)
                    break;
            }
            else if(Other.bWorldGeometry || ((Other.bBlockActors || Other.bProjTarget) && !IsPredicted(Other)))
                break;
            Other = None;
        }
        return Other;
    }

    // First find where the shot stops against anything that isn't lag
    // compensated, then look for a copy in front of that point
    foreach Tracer.TraceActors(class'Actor', Other, HitLocation, HitNormal, End, Start)
    {
        if(Other.bWorldGeometry || ((Other.bBlockActors || Other.bProjTarget) && !IsPredicted(Other)))
            break;
        Other = None;
    }
    if(Other != None)
        NewEnd = HitLocation;
    else
        NewEnd = End;

    // TraceActors runs this body for every hit, not just copies; for other
    // hits C keeps its last value (None at first), so check it
    foreach Tracer.TraceActors(class'PawnCollisionCopy', C, CopyHitLocation, CopyHitNormal, NewEnd, Start)
    {
        if(C != None && C.CopiedPawn != None && C.CopiedPawn != Shooter)
        {
            HitCopy = C;
            break;
        }
    }
    if(HitCopy == None)
        return Other;

    HitLocation = CopyHitLocation;
    HitNormal = CopyHitNormal;
    return HitCopy;
}

// Runs for every hit in the TraceActors loops: final skips the by-name function
// lookup, and one cast replaces each IsA + cast pair
static final function bool IsPredicted(actor A)
{
   local Vehicle V;

   if(A == none || xPawn(A) != None)
       return true;
   //Fix up vehicle a bit, we still wanna predict if its in the list w/o a driver
   V = Vehicle(A);
   return V != None && V.Driver != None;
}

// Whether a NewNet shot may start from the eye position V its client sent. The
// client's eye is smoothed (steps, crouching, view bob) and the server's isn't, so
// the height is judged against the range a smoothed eye can be in. ClientLag is the
// shot's uncapped rewind time (PingDT), about the shooter's round trip.
final function bool IsReasonableFireStart(Pawn P, vector V, float ClientLag)
{
    local vector D;
    local UTComp_xPawn X;  // PUSH-GRACE
    local float Extra;     // PUSH-GRACE

    if(P == None)
        return true;

    D = V - P.Location;
    D.Z -= P.BaseEyeHeight;
    if(D.X*D.X + D.Y*D.Y < 1250.0 && Abs(D.Z) < 50.0)
        return true;

    // PUSH-GRACE: a hit that reached the server first pushed the shooter (and put a
    // walking pawn in falling physics, which drops its dodges and most of its control).
    // The client only learns of it from the position correction, about one round trip
    // later, so a shot fired meanwhile starts where the client was without the push.
    // Allow for the drift since the push began, if the client can't have been corrected
    // yet and the start is in sight of the server's eye.
    if(!bPushedFireStartGrace)                                                      // PUSH-GRACE
        return false;                                                               // PUSH-GRACE
    X = UTComp_xPawn(P);                                                            // PUSH-GRACE
    if(X == None || Level.TimeSeconds - X.NewNetPushLast > ClientLag + AverDT + PUSH_GRACE_SLACK) // PUSH-GRACE
        return false;                                                               // PUSH-GRACE
    Extra = FMin((Level.TimeSeconds - X.NewNetPushStart)                            // PUSH-GRACE
        * (X.NewNetPushSpeed + X.DodgeSpeedFactor * X.GroundSpeed), PUSH_GRACE_MAX); // PUSH-GRACE
    if(Abs(D.Z) >= 50.0 + Extra)                                                    // PUSH-GRACE
        return false;                                                               // PUSH-GRACE
    Extra += 35.36;                                                                 // PUSH-GRACE
    if(D.X*D.X + D.Y*D.Y >= Extra*Extra)                                            // PUSH-GRACE
        return false;                                                               // PUSH-GRACE
    return FastTrace(V, P.Location + P.BaseEyeHeight * vect(0,0,1));               // PUSH-GRACE
}


function SetupTeamOverlay()
{
    if((!bEnableTeamOverlay && !bEnablePowerupsOverlay) || !Level.Game.bTeamGame)
        return;
    if (OverlayClass==None)
    {
        OverlayClass=Spawn(class'UTComp_OverlayUpdate', self);
        OverlayClass.UTCompMutator=self;
        OverlayClass.InitializeOverlay();
    }
}

function SetupWarmup()
{
    if(Level.Game.IsA('UTComp_ClanArena'))
    {
       if(!bEnableWarmup)
       {
           bEnableWarmup=true;
           WarmupTime = 30.0;
       }
    }
    else if(!bEnableWarmup || Level.Game.IsA('ASGameInfo') || Level.Game.IsA('Invasion') || Level.Title~="Bollwerk Ruins 2004 - Pro Edition")
    {
        bWarmupDisabled = true;
        return;
    }

    if(WarmupInfo==None)
        WarmupInfo=Spawn(WarmupClass, self);

    WarmupInfo.iWarmupTime=WarmupTime;

    WarmupInfo.fReadyPercent=WarmupReadyPercentRequired;
    WarmupInfo.InitializeWarmup();
}

function SetupVoting()
{
    if(!bEnableVoting)
        return;
    if(VotingClass==None)
    {
        VotingClass=Spawn(class'UTComp_VotingHandler', self);
        VotingClass.fVotingTime=VotingTimeLimit;
        VotingClass.fVotingPercent=VotingPercentRequired;
        VotingClass.InitializeVoting();
        VotingClass.UTCompMutator=Self;
    }
}

function SetupStats()
{
    Class'XWeapons.TransRecall'.Default.Transmaterials[0]=None;
    Class'XWeapons.TransRecall'.Default.Transmaterials[1]=None;

    if(!bEnableWeaponStats)
        return;
    if(bEnableEnhancedNetcode)
        class'XWeapons.ShieldFire'.default.AutoFireTestFreq=0.05;

    class'XWeapons.AssaultRifle'.default.FireModeClass[0] = Class'UTComp_AssaultFire';
    class'XWeapons.AssaultRifle'.default.FireModeClass[1] = Class'UTComp_AssaultGrenade';

    class'XWeapons.BioRifle'.default.FireModeClass[0] = Class'UTComp_BioFire';
    class'XWeapons.BioRifle'.default.FireModeClass[1] = Class'UTComp_BioChargedFire';

    class'XWeapons.ShockRifle'.default.FireModeClass[0] = Class'UTComp_ShockBeamFire';
    class'XWeapons.ShockRifle'.default.FireModeClass[1] = Class'UTComp_ShockProjFire';

    class'XWeapons.LinkGun'.default.FireModeClass[0] = Class'UTComp_LinkAltFire';
    class'XWeapons.LinkGun'.default.FireModeClass[1] = Class'UTComp_LinkFire';

    class'XWeapons.MiniGun'.default.FireModeClass[0] = Class'UTComp_MinigunFire';
    class'XWeapons.MiniGun'.default.FireModeClass[1] = Class'UTComp_MinigunAltFire';

    class'XWeapons.FlakCannon'.default.FireModeClass[0] = Class'UTComp_FlakFire';
    class'XWeapons.FlakCannon'.default.FireModeClass[1] = Class'UTComp_FlakAltFire';

    class'XWeapons.RocketLauncher'.default.FireModeClass[0] = Class'UTComp_RocketFire';
    class'XWeapons.RocketLauncher'.default.FireModeClass[1] = Class'UTComp_RocketMultiFire';

    class'XWeapons.SniperRifle'.default.FireModeClass[0]= Class'UTComp_SniperFire';
    class'UTClassic.ClassicSniperRifle'.default.FireModeClass[0]= Class'UTComp_ClassicSniperFire';

    class'Onslaught.ONSMineLayer'.default.FireModeClass[0] = Class'UTComp_ONSMineThrowFire';

    class'Onslaught.ONSGrenadeLauncher'.default.FireModeClass[0] =Class'UTComp_ONSGrenadeFire';

    class'OnsLaught.ONSAvril'.default.FireModeClass[0] =Class'UTComp_ONSAvrilFire';

    class'XWeapons.SuperShockRifle'.default.FireModeClass[0]=class'UTComp_SuperShockBeamFire';
    class'XWeapons.SuperShockRifle'.default.FireModeClass[1]=class'UTComp_SuperShockBeamFire';

 }


simulated function Tick(float DeltaTime)
{
    local PlayerController PC;
    local Mutator M;
    local int x;
    local rotator R;
    local Pawn P;

    if(Role == ROLE_Authority && Level.Game != None && Level.Game.bGameEnded && !bEndGameSoundPlayed)
    {
        bEndGameSoundPlayed = true;
        PlayEndGameSound();
    }

    //if(Level.NetMode==NM_DedicatedServer)
    if(Level.NetMode==NM_DedicatedServer || Level.NetMode == NM_ListenServer)
    {
        if(bEnhancedNetCodeEnabledAtStartOfMap)
        {
            if (bDefaultWeaponsChanged == false) {
                bDefaultWeaponsChanged = true;
                // replace DefaultWeaponName (fix for simple Arena mutators)
                for(M = Level.Game.BaseMutator; M != None; M = M.NextMutator)
                    if (M.DefaultWeaponName != "")
                        for (x = 0; x < ArrayCount(ReplacedWeaponClasses); x++)
                            if (M.DefaultWeaponName ~= WeaponClassNames[x])
                                M.DefaultWeaponName = string(WeaponClasses[x]);
            }

            ClientTimeStamp+=DeltaTime;
            counter+=1;
            StampArray[counter & 255] = ClientTimeStamp; // & is native int math; % is float-only
            AverDT = (9.0*AverDT + DeltaTime) * 0.1;

            // Send the tick count to clients in the rotation of the TimeStamp pawn
            if(countercontroller==none)
                countercontroller = spawn(class'TimeStamp_Controller');

            if(countercontroller != none && countercontroller.Pawn == none)
            {
                P = spawn(countercontroller.PawnClass);
                countercontroller.Possess(P);
            }

            R.Yaw = (counter & 255) << 8;
            R.Pitch = counter & ~255; // (counter/256)*256

            if(countercontroller.Pawn != None)
                countercontroller.Pawn.SetRotation(R);

            if(ClientTimeStamp > LastReplicatedAverDT + AVERDT_SEND_PERIOD)
            {
                StampInfo.ReplicatedAverDT(AverDT);
                LastReplicatedAverDT = ClientTimeStamp;
            }
        }
        else
        {
            if (bDefaultWeaponsChanged == false) {
                bDefaultWeaponsChanged = true;
                // replace DefaultWeaponName (fix for simple Arena mutators)
                for(M = Level.Game.BaseMutator; M != None; M = M.NextMutator)
                    if (M.DefaultWeaponName != "")
                        for (x = 0; x < ArrayCount(ReplacedWeaponClasses); x++)
                            if (M.DefaultWeaponName ~= WeaponClassNames[x])
                                M.DefaultWeaponName = string(WeaponClassesUTComp[x]);
            }
        }

        if (!bEnableAutoDemoRec || bDemoStarted || (default.bEnableWarmup && !bWarmupDisabled) || Level.Game.bWaitingToStartMatch)
            return;
        else
           AutoDemoRecord();
        return;
    }

    if( FPM==None && Level.NetMode == NM_Client)
        FPM = Spawn(Class'FakeProjectileManager');

    if(!bHasInteraction)
    {
        PC=Level.GetLocalPlayerController();

        if(PC!=None && BS_xPlayer(PC) != None)
        {
            BS_xPlayer(PC).Overlay = UTComp_Overlay(PC.Player.InteractionMaster.AddInteraction(string(class'UTComp_Overlay'), PC.Player));
            bHasInteraction=True;
            class'DamTypeLinkShaft'.default.bSkeletize=false;
        }
    }

    // A network client has nothing left to do here once both are set up (standalone
    // keeps ticking for the end-of-game sound above).
    if(bHasInteraction && FPM != None && Level.NetMode == NM_Client)
        Disable('Tick');
}

simulated final function float GetStamp(int stamp)
{
   return StampArray[stamp & 255]; // also keeps a bad (negative) client stamp in range
}

function ReplacePawnAndPC()
{
    if(Level.Game.DefaultPlayerClassName~="xGame.xPawn")
        Level.Game.DefaultPlayerClassName=string(class'UTComp_xPawn');
    if(class'xPawn'.default.ControllerClass==class'XGame.XBot') //bots don't skin otherwise
        class'xPawn'.default.ControllerClass=class'UTComp_xBot';

    Level.Game.PlayerControllerClassName=string(class'BS_xPlayer');
}

function SpawnReplicationClass()
{
    local int i;
    if(RepInfo==None)
        RepInfo=Spawn(class'UTComp_ServerReplicationInfo', self);
    
    RepInfo.bEnableVoting=bEnableVoting;
    RepInfo.EnableBrightSkinsMode=Clamp(EnableBrightSkinsMode,1,3);
    RepInfo.bEnableClanSkins=bEnableClanSkins;
    RepInfo.bEnableTeamOverlay=bEnableTeamOverlay;
    RepInfo.bEnablePowerupsOverlay=bEnablePowerupsOverlay;
    RepInfo.EnableHitSoundsMode=EnableHitSoundsMode;
    RepInfo.bEnableWarmup=bEnableWarmup;
    RepInfo.bEnableWeaponStats=bEnableWeaponStats;
    RepInfo.bEnablePowerupStats=bEnablePowerupStats;
    RepInfo.bEnableBrightskinsVoting=bEnableBrightskinsVoting;
    RepInfo.bEnableHitsoundsVoting=bEnableHitsoundsVoting;
    RepInfo.bEnableWarmupVoting=bEnableWarmupVoting;
    RepInfo.bEnableTeamOverlayVoting=bEnableTeamOverlayVoting;
    RepInfo.bEnablePowerupsOverlayVoting=bEnablePowerupsOverlayVoting;
    RepInfo.bEnableMapVoting=bEnableMapVoting;
    RepInfo.bEnableGametypeVoting=bEnableGametypeVoting;
    RepInfo.ServerMaxPlayers=ServerMaxPlayers;
    RepInfo.bEnableDoubleDamage=bEnableDoubleDamage;
    RepInfo.bEnableDoubleDamageVoting=bEnableDoubleDamageVoting;
    RepInfo.MaxPlayersClone=Level.Game.MaxPlayers;
    RepInfo.bEnableAdvancedVotingOptions=bEnableAdvancedVotingOptions;
    RepInfo.bEnableTimedOvertimeVoting=bEnableTimedOvertimeVoting;
    RepInfo.bEnableTimedOvertime=bEnableTimedOvertime;
    RepInfo.bEnableEnhancedNetcode=bEnableEnhancedNetcode;
    RepInfo.bEnableEnhancedNetcodeVoting=bEnableEnhancedNetcodeVoting;
    RepInfo.MaxMultiDodges = MaxMultiDodges;
    RepInfo.MinNetSpeed = MinNetSpeed;
    RepInfo.MaxNetSpeed = MaxNetSpeed;
    RepInfo.bShieldFix=bShieldFix;
    RepInfo.bAllowRestartVoteEvenIfMapVotingIsTurnedOff = bAllowRestartVoteEvenIfMapVotingIsTurnedOff;

    RepInfo.NewNetUpdateFrequency = NewNetUpdateFrequency;
    RepInfo.PingTweenTime = PingTweenTime;
    RepInfo.NodeIsolateBonusPct=NodeIsolateBonusPct;
    RepInfo.VehicleHealScore=VehicleHealScore;
    RepInfo.VehicleDamagePoints=VehicleDamagePoints;
    RepInfo.PowerCoreScore=PowerCoreScore;
    RepInfo.PowerNodeScore=PowerNodeScore;
    RepInfo.NodeHealBonusPct=NodeHealBonusPct;
    RepInfo.bNodeHealBonusForLockedNodes = bNodeHealBonusForLockedNodes;
    RepInfo.bNodeHealBonusForConstructor = bNodeHealBonusForConstructor;
    RepInfo.bSilentAdmin=bSilentAdmin;
    RepInfo.bEnableWhitelist=bEnableWhitelist;
    RepInfo.bUseWhitelist=bUseWhitelist;
    RepInfo.WhitelistBanMessage=WhitelistBanMessage;
    RepInfo.bUseDefaultScoreboardColor = bUseDefaultScoreboardColor;
    RepInfo.bDebugLogging = bDebugLogging;
    RepInfo.bAllowColorWeapons = bAllowColorWeapons;
    RepInfo.bDamageIndicator = bDamageIndicator;
    RepInfo.bEnableEmoticons = bEnableEmoticons;
    RepInfo.bKeepMomentumOnLanding = bKeepMomentumOnLanding;

    RepInfo.MaxSavedMoves = MaxSavedMoves;
    RepInfo.bTrimSavedMoves = bTrimSavedMoves; // MOVE-TRIM
    RepInfo.bMergeMoves = bMergeMoves; // MOVE-MERGE
    RepInfo.bClientLinkBeamHits = bClientLinkBeamHits; // LINK-AIM
    RepInfo.NetMoveDelta = NetMoveDelta;
    RepInfo.MaxResponseTime = MaxResponseTime;
    // ServerMove() clamps with the instance value, which PlayerController.PostBeginPlay() copies
    // from the class default; clients set their own default from RepInfo
    class'BS_xPlayer'.default.MaxResponseTime = MaxResponseTime;
    RepInfo.bMoveErrorAccumFix = bMoveErrorAccumFix;
    RepInfo.MoveErrorAccumFixValue = MoveErrorAccumFixValue;
    RepInfo.VehicleUpdateMode = Min(VehicleUpdateMode, 2);
    RepInfo.SpectatorUpdateRate = SpectatorUpdateRate;
    // SPEC-CAM: server only, and never on a listen server, whose own player is drawn
    // from the same function. Set every map so an old value never lingers.
    if (Level.NetMode == NM_DedicatedServer && SpectatorCameraRate > 0)                  // SPEC-CAM
        class'BS_xPlayer'.default.SpectatorCameraInterval = 1.0 / SpectatorCameraRate;    // SPEC-CAM
    else                                                                                  // SPEC-CAM
        class'BS_xPlayer'.default.SpectatorCameraInterval = 0;                            // SPEC-CAM
    RepInfo.SlopeClearance = FClamp(SlopeClearance, 0.0, 1.0);

    RepInfo.bLimitTaunts = bLimitTaunts;
    RepInfo.TauntCount = TauntCount;

    RepInfo.bAllowTeamRadar = bAllowTeamRadar;
    RepInfo.bAllowTeamRadarMap = bAllowTeamRadarMap;
    RepInfo.TeamRadarCullDistance = TeamRadarCullDistance;
	
	RepInfo.bDisableCameraShake = bDisableCameraShake;
	RepInfo.bAllowTerrainDodge = bAllowTerrainDodge;
    RepInfo.bSpectatorVoiceChat = bSpectatorVoiceChat;
    RepInfo.bInstantLeaveLogout = bInstantLeaveLogout; // LEAVE-LOGOUT

    for(i=0; i<VotingGametype.Length && i<ArrayCount(RepInfo.VotingNames); i++)
        RepInfo.VotingNames[i]=VotingGametype[i].GameTypeName;

    for(i=0; i<VotingGametype.Length && i<ArrayCount(RepInfo.VotingOptions); i++)
        RepInfo.VotingOptions[i]=VotingGametype[i].GameTypeOptions;

    if(Level.Game.IsA('CTFGame') || Level.Game.IsA('ONSOnslaughtGame') || Level.Game.IsA('ASGameInfo') || Level.Game.IsA('xBombingRun')
    || Level.Game.IsA('xMutantGame') || Level.Game.IsA('xLastManStandingGame') || Level.Game.IsA('xDoubleDom') || Level.Game.IsA('Invasion'))
    {
       bEnableTimedOvertime=False;
    }

    RepInfo.NetUpdateTime=Level.TimeSeconds-1;
}

function PostBeginPlay()
{
	local UTComp_GameRules G;
	local mutator M;
	local string URL;

  if (bDebugLogging) log("Starting PostBeginPlay...",'MutUTComp');
	Super.PostBeginPlay();

	URL = Level.GetLocalURL();
	URL = Mid(URL, InStr(URL, "?"));
	ParseURL(URl);
    SetupTeamOverlay();
    SetupWarmup();
    SpawnReplicationClass();
	FixVoice();
    if (bSpectatorVoiceChat)
        SetTimer(1.0, true);

    G = spawn(class'UTComp_GameRules');
    G.UTCompMutator=self;
	G.OVERTIMETIME=TimedOverTimeLength;

    Level.Game.AddGameModifier(G);

    if(ONSOnslaughtGame(Level.Game) != none)
    {
        ONSGameRules = Spawn(Class'UTComp_ONSGameRules', self);
        ONSGameRules.OPInitialise();
        Level.Game.AddGameModifier(ONSGameRules);

		ONSOnslaughtGame(Level.Game).GameUMenuType = string(Class'UTComp_ONSLoginMenu');

    }

    if(StampInfo == none && bEnhancedNetCodeEnabledAtStartOfMap)
       StampInfo = Spawn(class'TimeStamp');

    for(M=Level.Game.BaseMutator; M!=None; M=M.NextMutator)
    {
        if(string(M.Class)~="SpawnGrenades.MutSN")
            return;
    }
    class'GrenadeAmmo'.default.InitialAmount = NumGrenadesOnSpawn;
    if (bDebugLogging) log("Finished PostBeginPlay...",'MutUTComp');
}

// use 96WB
function FixVoice()
{
	if(Level.Game.VoiceReplicationInfo != None)
	{
		Level.Game.VoiceReplicationInfo.VoIPInternetCodecs[0]="CODEC_96WB";
		Level.Game.VoiceReplicationInfo.VoIPInternetCodecs[1]="CODEC_48NB";
	}
}

// Keep public channels working once a mask goes negative; see UTComp_SpecVoiceMaskFix.
// The voice info exists by our PostBeginPlay, but makes its channels in its PostNetBeginPlay, which
// runs after ours while the level is loading, so this is done from the first Timer() instead.
function SpecVoiceFixMasks()
{
    local VoiceChatReplicationInfo VRI;
    local array<VoiceChatRoom> Rooms;
    local VoiceChatRoom Fix;
    local int i;

    VRI = Level.Game.VoiceReplicationInfo;
    if (VRI == None)
        return;

    Rooms = VRI.GetPublicChannels();
    for (i = 0; i < Rooms.Length; i++)
    {
        Fix = Spawn(class'UTComp_SpecVoiceMaskFix', Rooms[i]);
        if (Fix != None)
            Rooms[i].AddChild(Fix);
    }
    bSpecVoiceMasksFixed = Rooms.Length > 0 || !VRI.bEnableVoiceChat;
}

// Only runs with bSpectatorVoiceChat. Stock never lets someone who connects as a spectator into a
// voice channel (see BS_xPlayer.SpecVoiceAutoJoin), so queue each one and join them to Public.
function Timer()
{
    local Controller C;
    local BS_xPlayer PC;
    local int i;

    if (!bSpecVoiceMasksFixed)
        SpecVoiceFixMasks();

    // PlayerIDs come from GameInfo.CurrentID++, so the list is only walked after someone logs in.
    // UTV proxies stay out: their viewers would hear Public.
    if (Level.Game.CurrentID != SpecVoiceNextID)
    {
        for (C = Level.ControllerList; C != None; C = C.NextController)
        {
            PC = BS_xPlayer(C);
            if (PC != None && PC.PlayerReplicationInfo != None && PC.PlayerReplicationInfo.PlayerID >= SpecVoiceNextID
                && PC.PlayerReplicationInfo.bOnlySpectator && UTV_BS_xPlayer(PC) == None && NetConnection(PC.Player) != None)
            {
                i = SpecVoiceQueue.Length;
                SpecVoiceQueue.Length = i + 1;
                SpecVoiceQueue[i].PC = PC;
                SpecVoiceQueue[i].JoinTime = Level.TimeSeconds + SPECVOICE_JOIN_DELAY;
            }
        }
        SpecVoiceNextID = Level.Game.CurrentID;
    }

    for (i = SpecVoiceQueue.Length - 1; i >= 0; i--)
    {
        if (SpecVoiceQueue[i].PC == None || SpecVoiceQueue[i].PC.bDeleteMe)
            SpecVoiceQueue.Remove(i, 1);
        else if (Level.TimeSeconds >= SpecVoiceQueue[i].JoinTime)
        {
            SpecVoiceQueue[i].PC.SpecVoiceAutoJoin();
            SpecVoiceQueue.Remove(i, 1);
        }
    }
}

function PlayEndGameSound()
{
    local Controller C;
    local string SoundName;

    if(EndGameSound.Length == 0)
        return;

    SoundName = EndGameSound[Rand(EndGameSound.Length)];
    if(SoundName == "")
        return;

    for(C = Level.ControllerList; C != None; C = C.NextController)
    {
        if(BS_xPlayer(C) != None)
            BS_xPlayer(C).ClientPlayEndGameSound(SoundName);
    }
}

simulated function bool InStrNonCaseSensitive(String S, string S2)
{
    local int i;
    for(i=0; i<=(Len(S)-Len(S2)); i++)
    {
        if(Mid(S, i, Len(s2))~=S2)
            return true;
    }
    return false;
}

function bool CheckReplacement(Actor Other, out byte bSuperRelevant)
{
    local LinkedReplicationInfo lPRI;
    local int x, i;
	local WeaponLocker L;
    local EmoticonsReplicationInfo EmoteInfo;

    bSuperRelevant = 0;
   if(Other.IsA('pickup') && Level.Game!=None && Level.Game.IsA('utcomp_clanarena'))
        return false;
    if (Controller(Other) != None && MessagingSpectator(Other) == None && ONSOnslaughtGame(Level.Game) != none )
		Controller(Other).PlayerReplicationInfoClass = class'UTComp_ONSPlayerReplicationInfo';
    
    if ( GameReplicationInfo(Other) != None && bFastWeaponSwitch)
    {
        GameReplicationInfo(Other).bFastWeaponSwitching = true;
    }

    if(bEnhancedNetCodeEnabledAtStartOfMap)
    {
        // use NewNet weapons
        if (xWeaponBase(Other) != None)
    	{
	    	for (x = 0; x < ArrayCount(ReplacedWeaponClasses); x++)
	    		if (xWeaponBase(Other).WeaponType == ReplacedWeaponClasses[x])
	    		{
                	xWeaponBase(Other).WeaponType = WeaponClasses[x];
                 }
	    	         	return true;

        }
	    else if (WeaponPickup(Other) != None)
    	{
             for (x = 0; x < ArrayCount(ReplacedWeaponPickupClasses); x++)
		    	if ( Other.Class == ReplacedWeaponPickupClasses[x])
		    	{
                    ReplaceWith(Other, WeaponPickupClassNames[x]);
                    return false;
	     		}
	        //sigh, need this in case we can't change the wep-base
    	}
    	else if (WeaponLocker(Other) != None)
    	{
    		if(Level.Game.IsA('UTComp_ClanArena'))
                L.GotoState('Disabled');
            L = WeaponLocker(Other);
    		for (x = 0; x < ArrayCount(ReplacedWeaponClasses); x++)
    			for (i = 0; i < L.Weapons.Length; i++)
    				if (L.Weapons[i].WeaponClass == ReplacedWeaponClasses[x])
    					L.Weapons[i].WeaponClass = WeaponClasses[x];
    		return true;
    	}
	}
    else
    {
        // use UTComp weapons
        if (xWeaponBase(Other) != None)
    	{
	    	for (x = 0; x < ArrayCount(ReplacedWeaponClasses); x++)
	    		if (xWeaponBase(Other).WeaponType == ReplacedWeaponClasses[x])
	    		{
                	xWeaponBase(Other).WeaponType = WeaponClassesUTComp[x];
                 }
	    	         	return true;

        }
	    else if (WeaponPickup(Other) != None)
    	{
             for (x = 0; x < ArrayCount(ReplacedWeaponPickupClasses); x++)
		    	if ( Other.Class == ReplacedWeaponPickupClasses[x])
		    	{
                    ReplaceWith(Other, WeaponPickupClassNamesUTComp[x]);
                    return false;
	     		}
	        //sigh, need this in case we can't change the wep-base
    	}
    	else if (WeaponLocker(Other) != None)
    	{
            L = WeaponLocker(Other);
    		for (x = 0; x < ArrayCount(ReplacedWeaponClasses); x++)
    			for (i = 0; i < L.Weapons.Length; i++)
    				if (L.Weapons[i].WeaponClass == ReplacedWeaponClasses[x])
    					L.Weapons[i].WeaponClass = WeaponClassesUTComp[x];
    		return true;
    	}
    }

    if (PlayerReplicationInfo(Other)!=None)
    {
        if(PlayerReplicationInfo(Other).CustomReplicationInfo!=None)
        {
            lPRI=PlayerReplicationInfo(Other).CustomReplicationInfo;
            while(lPRI.NextReplicationInfo!=None)
            {
                 lPRI=lPRI.NextReplicationInfo;
            }
            lPRI.NextReplicationInfo=Spawn(class'UTComp_PRI', Other.Owner);
            if(bEnhancedNetCodeEnabledAtStartOfMap)
                lPRI.NextReplicationInfo.NextReplicationInfo = Spawn(class'NewNet_PRI', Other.Owner);
        }
        else
        {
            PlayerReplicationInfo(Other).CustomReplicationInfo=Spawn(class'UTComp_PRI', Other.Owner);
            if(bEnhancedNetCodeEnabledAtStartOfMap)
                PlayerReplicationInfo(Other).CustomReplicationInfo.NextReplicationInfo = Spawn(class'NewNet_PRI', Other.Owner);
        }
    }

    if(BS_xPlayer(Other) != None && BS_xPlayer(Other).EmoteInfo == None && bEnableEmoticons)
    {
        EmoteInfo = spawn(class'EmoticonsReplicationInfo', Other);
        EmoteInfo.EmoteActor = EmoteActor;
        BS_xPlayer(Other).EmoteInfo = EmoteInfo;
    }

    if (Other.IsA('UDamagePack') && !GetDoubleDamage())
    {
       return false;
    }
    return true;
}

function bool SniperCheckReplacement( Actor Other, out byte bSuperRelevant )
{
	local int i;
	local WeaponLocker L;

	bSuperRelevant = 0;
    if ( xWeaponBase(Other) != None )
    {
		if ( xWeaponBase(Other).WeaponType == class'UTClassic.ClassicSniperRifle' )
			xWeaponBase(Other).WeaponType = class'XWeapons.SniperRifle';
	}
	else if ( ClassicSniperRiflePickup(Other) != None )
		ReplaceWith( Other, "XWeapons.SniperRiflePickup");
	else if ( ClassicSniperAmmoPickup(Other) != None )
		ReplaceWith( Other, "XWeapons.SniperAmmoPickup");
	else if ( WeaponLocker(Other) != None )
	{
		L = WeaponLocker(Other);
		for (i = 0; i < L.Weapons.Length; i++)
			if (L.Weapons[i].WeaponClass == class'ClassicSniperRifle')
				L.Weapons[i].WeaponClass = class'SniperRifle';
		return true;
	}
	else
		return true;
	return false;
}

function bool getDoubleDamage()
{
   return bEnableDoubleDamage;
}


function ModifyLogin(out string Portal, out string Options)
{
    local bool bSeeAll;
	local bool bSpectator;


    if (Level.game == none) {
		Log ("utv2004s: Level.game is none?");
		return;
	}

	if (origcontroller != "") {
		Level.Game.PlayerControllerClassName = origcontroller;
		Level.Game.PlayerControllerClass = origcclass;
		origcontroller = "";
	}

    bSpectator = ( Level.Game.ParseOption( Options, "SpectatorOnly" ) ~= "1" );
    bSeeAll = ( Level.Game.ParseOption( Options, "UTVSeeAll" ) ~= "true" );

	if (bSeeAll && bSpectator) {
		Log ("utv2004s: Creating utv controller");
		origcontroller = Level.Game.PlayerControllerClassName;
		origcclass = Level.Game.PlayerControllerClass;
		Level.Game.PlayerControllerClassName = string(class'UTV_BS_xPlayer');
		Level.Game.PlayerControllerClass = none;
	}

    /*
    When client initializes in BS_xPlayer it sets its own scoreboard anyway, this is not needed

    if (bDebugLogging)  
        log("Initial ScoreboardType="$Level.Game.ScoreBoardType$" MAXPLAYERS="$Level.Game.MaxPlayers,'MutUTComp');

    if(Level.Game.IsA('ONSOnslaughtGame'))
        Level.Game.ScoreBoardType=string(class'UTComp_ScoreBoardONS');
    else if(Level.Game.IsA('xCTFGame'))
        Level.Game.ScoreBoardType=string(class'UTComp_ScoreBoardCTF');
    else if (Level.Game.IsA('xMutantGame')) 
        Level.Game.ScoreBoardType=string(class'UTComp_ScoreBoardMutant');
    else if (Level.Game.IsA('ASGameInfo')) 
        Level.Game.ScoreBoardType=string(class'UTComp_ScoreBoardAS');
    else if (Level.Game.IsA('xTeamGame')) 
        Level.Game.ScoreBoardType=string(class'UTComp_ScoreBoardTDM');
    else 
        Level.Game.ScoreBoardType=string(class'UTComp_ScoreBoard');
	  
	if (bDebugLogging) 
        log("ModifyLogin ScoreboardType="$Level.Game.ScoreBoardType,'MutUTComp');
    */
	
    Super.ModifyLogin(Portal, Options);

    if(level.game.hudtype~="xInterface.HudCTeamDeathmatch")
        Level.Game.HudType=string(class'UTComp_HudCTeamDeathmatch');
    else if(level.game.hudtype~="xInterface.HudCDeathmatch")
        Level.Game.HudType=string(class'UTComp_HudCDeathmatch');
    else if(level.game.hudtype~="xInterface.HudCBombingRun")
        Level.Game.HudType=string(class'UTComp_HudCBombingRun');
    else if(level.game.hudtype~="xInterface.HudCCaptureTheFlag")
        Level.Game.HudType=string(class'UTComp_HudCCaptureTheFlag');
    else if(level.game.hudtype~="xInterface.HudCDoubleDomination")
        Level.Game.HudType=string(class'UTComp_HudCDoubleDomination');
    else if(level.game.hudtype~="Onslaught.ONSHUDOnslaught")
        Level.Game.HudType=string(class'UTComp_ONSHUDOnslaught');
    else if(level.game.hudtype~="SkaarjPack.HUDInvasion")
        Level.Game.HudType=string(class'UTComp_HudInvasion');
    else if(level.game.hudtype~="BonusPack.HudLMS")
        Level.Game.HudType=string(class'UTComp_HudLMS');
    else if(level.game.hudtype~="BonusPack.HudMutant")
        Level.Game.HudType=string(class'UTComp_HudMutant');
    else if(level.game.hudtype~="ut2k4assault.Hud_Assault")
        Level.Game.HudType=string(class'UTComp_Hud_Assault');
}

function GetServerPlayers( out GameInfo.ServerResponseLine ServerState )
{
    local int i;

    if(!Level.Game.bTeamGame)
        return;

    if(bShowTeamScoresInServerBrowser && TeamGame(Level.Game).Teams[0]!=None)
    {
        i = ServerState.PlayerInfo.Length;
        ServerState.PlayerInfo.Length = i+1;
        ServerState.PlayerInfo[i].PlayerName = Chr(0x1B)$chr(10)$chr(245)$chr(10)$"Red Team Score";
        ServerState.PlayerInfo[i].Score = TeamGame(Level.Game).Teams[0].Score;
    }

    if(bShowTeamScoresInServerBrowser && TeamGame(Level.Game).Teams[1]!=None)
    {
        i = ServerState.PlayerInfo.Length;
        ServerState.PlayerInfo.Length = i+1;
        ServerState.PlayerInfo[i].PlayerName =  Chr(0x1B)$chr(10)$chr(245)$chr(10)$"Blue Team Score";
        ServerState.PlayerInfo[i].Score = TeamGame(Level.Game).Teams[1].Score;
    }
}

function ServerTraveling(string URL, bool bItems)
{
   class'xPawn'.default.ControllerClass=class'XGame.XBot';

   class'XWeapons.ShockRifle'.default.FireModeClass[1]=Class'XWeapons.ShockProjFire';
   class'GrenadeAmmo'.default.InitialAmount = 4;

   class'XWeapons.AssaultRifle'.default.FireModeClass[0] = Class'XWeapons.AssaultFire';
   class'XWeapons.AssaultRifle'.default.FireModeClass[1] = Class'XWeapons.AssaultGrenade';

    class'XWeapons.BioRifle'.default.FireModeClass[0] = Class'XWeapons.BioFire';
    class'XWeapons.BioRifle'.default.FireModeClass[1] = Class'XWeapons.BioChargedFire';

    class'XWeapons.ShockRifle'.default.FireModeClass[0] = Class'XWeapons.ShockBeamFire';
    class'XWeapons.ShockRifle'.default.FireModeClass[1] = Class'XWeapons.ShockProjFire';

    class'XWeapons.LinkGun'.default.FireModeClass[0] = Class'XWeapons.LinkAltFire';
    class'XWeapons.LinkGun'.default.FireModeClass[1] = Class'XWeapons.LinkFire';

    class'XWeapons.MiniGun'.default.FireModeClass[0] = Class'XWeapons.MinigunFire';
    class'XWeapons.MiniGun'.default.FireModeClass[1] = Class'XWeapons.MinigunAltFire';

    class'XWeapons.FlakCannon'.default.FireModeClass[0] = Class'XWeapons.FlakFire';
    class'XWeapons.FlakCannon'.default.FireModeClass[1] = Class'XWeapons.FlakAltFire';

    class'XWeapons.RocketLauncher'.default.FireModeClass[0] = Class'XWeapons.RocketFire';
    class'XWeapons.RocketLauncher'.default.FireModeClass[1] = Class'XWeapons.RocketMultiFire';

    class'XWeapons.SniperRifle'.default.FireModeClass[0]= Class'XWeapons.SniperFire';
    class'UTClassic.ClassicSniperRifle'.default.FireModeClass[0]= Class'UTClassic.ClassicSniperFire';

    class'Onslaught.ONSMineLayer'.default.FireModeClass[0] = Class'Onslaught.ONSMineThrowFire';

    class'Onslaught.ONSGrenadeLauncher'.default.FireModeClass[0] =Class'UTComp_ONSGrenadeFire';

    class'Onslaught.ONSAVRiL'.default.FireModeClass[0] =Class'Onslaught.ONSAVRiLFire';

    class'XWeapons.SuperShockRifle'.default.FireModeClass[0]=class'XWeapons.SuperShockBeamFire';
    class'XWeapons.SuperShockRifle'.default.FireModeClass[1]=class'XWeapons.SuperShockBeamFire';

   ParseUrl(Url);

   Super.ServerTraveling(url, bitems);
}

function ParseURL(string Url)
{
   local string Skinz0r, Sounds, overlay, powerupsOverlay, warmup, dd, TimedOver
   , TimedOverLength, grenadesonspawn, enableenhancednetcode, suicideIntervalString
   , fws, allowTeamRadar, allowTeamRadarMap, utcompmovement, starthealth, startarmor
   , maxdodges;
   local array<string> Parts;
   local int i;


    Split(Url, "?", Parts);

   for(i=0; i<Parts.Length; i++)
   {
       if(Parts[i]!="")
       {
           if(Left(Parts[i],Len("BrightSkinsMode"))~= "BrightSkinsMode")
               Skinz0r=Right(Parts[i], Len(Parts[i])-Len("BrightSkinsMode")-1);
           if(Left(Parts[i],Len("HitSoundsMode"))~= "HitSoundsMode")
               Sounds=Right(Parts[i], Len(Parts[i])-Len("HitSoundsMode")-1);
           if(Left(Parts[i],Len("EnableTeamOverlay"))~= "EnableTeamOverlay")
               Overlay=Right(Parts[i], Len(Parts[i])-Len("EnableTeamOverlay")-1);
           if (Left(Parts[i],Len("EnablePowerupsOverlay"))~= "EnablePowerupsOverlay")
               PowerupsOverlay=Right(Parts[i], Len(Parts[i])-Len("EnablePowerupsOverlay")-1);
           if(Left(Parts[i],Len("EnableWarmup"))~= "EnableWarmup")
               Warmup=Right(Parts[i], Len(Parts[i])-Len("EnableWarmup")-1);
           if(Left(Parts[i],Len("DoubleDamage"))~= "DoubleDamage")
               DD=Right(Parts[i], Len(Parts[i])-Len("DoubleDamage")-1);
           if(Left(Parts[i],Len("EnableTimedOverTime"))~= "EnableTimedOverTime")
               TimedOver=Right(Parts[i], Len(Parts[i])-Len("EnableTimedOverTime")-1);
           if(Left(Parts[i],Len("TimedOverTimeLength"))~= "TimedOverTimeLength")
               TimedOverLength=Right(Parts[i], Len(Parts[i])-Len("TimedOverTimeLength")-1);
           if(Left(Parts[i],Len("GrenadesOnSpawn"))~= "GrenadesOnSpawn")
               GrenadesOnSpawn=Right(Parts[i], Len(Parts[i])-Len("GrenadesOnSpawn")-1);
           if(Left(Parts[i],Len("EnableEnhancedNetcode"))~= "EnableEnhancedNetcode")
               EnableEnhancedNetcode=Right(Parts[i], Len(Parts[i])-Len("EnableEnhancedNetcode")-1);
           if (Left(Parts[i], Len("SuicideInterval")) ~= "SuicideInterval")
               suicideIntervalString = Right(Parts[i], Len(Parts[i])-Len("SuicideInterval")-1);
           if (Left(Parts[i], Len("fws")) ~= "fws")
               suicideIntervalString = Right(Parts[i], Len(Parts[i])-Len("fws")-1);
           if (Left(Parts[i], Len("allowTeamRadar")) ~= "allowTeamRadar")
               allowTeamRadar = Right(Parts[i], Len(Parts[i])-Len("allowTeamRadar")-1);
           if (Left(Parts[i], Len("allowTeamRadarMap")) ~= "allowTeamRadarMap")
               allowTeamRadarMap = Right(Parts[i], Len(Parts[i])-Len("allowTeamRadarMap")-1);
           if (Left(Parts[i], Len("utcompmovement")) ~= "utcompmovement")
               utcompmovement = Right(Parts[i], Len(Parts[i])-Len("utcompmovement")-1);
           if (Left(Parts[i], Len("startinghealth")) ~= "startinghealth")
               starthealth = Right(Parts[i], Len(Parts[i])-Len("startinghealth")-1);
           if (Left(Parts[i], Len("startingarmor")) ~= "startingarmor")
               startarmor = Right(Parts[i], Len(Parts[i])-Len("startingarmor")-1);
           if (Left(Parts[i], Len("MaxMultiDodges")) ~= "MaxMultiDodges")
               maxdodges = Right(Parts[i], Len(Parts[i])-Len("MaxMultiDodges")-1);

       }
   }
   if(Skinz0r !="" && int(Skinz0r)<4 && int(Skinz0r)>0)
   {
       default.EnableBrightskinsMode=Int(Skinz0r);
       EnableBrightskinsMode = default.EnableBrightskinsMode;
   }
   if(Sounds !="" && int(Sounds)<3 && int(Sounds)>=0)
   {
       default.EnableHitsoundsMode=Int(Sounds);
       EnableHitsoundsMode = default.EnableHitsoundsMode;
   }
   if(Overlay !="" && (Overlay~="False" || Overlay~="True"))
   {
       default.bEnableTeamOverlay=Overlay~="True";
       bEnableTeamOverlay = default.bEnableTeamOverlay;
   }
   if(PowerupsOverlay !="" && (PowerupsOverlay~="False" || PowerupsOverlay~="True"))
   {
       default.bEnablePowerupsOverlay=PowerupsOverlay~="True";
       bEnablePowerupsOverlay = default.bEnablePowerupsOverlay;
   }
   if(Warmup !="" && (Warmup~="False" || Warmup~="True"))
   {
       default.bEnableWarmup=(Warmup~="True");
       bEnableWarmup=default.bEnableWarmup;
   }
   if(DD !="" && (DD~="False" || DD~="True"))
   {
       default.bEnableDoubleDamage=(DD~="True");
       bEnableDoubleDamage = default.bEnableDoubleDamage;
   }
   if(fws !="" && (fws~="False" || fws~="True"))
   {
       default.bFastWeaponSwitch=(fws~="True");
       bFastWeaponSwitch = default.bFastWeaponSwitch;
   }
 
   if(TimedOverLength !="" && int(TimedOverLength)>=0)
   {
       if(int(TimedOverLength) == 0)
          default.bEnableTimedOverTime=false;
       else
       {
          default.TimedOvertimeLength=60*Int(TimedOverLength);
          default.bEnableTimedOverTime=True;
       }
       bEnableTimedOverTime = default.bEnableTimedOverTime;
       TimedOvertimeLength = default.TimedOvertimeLength;
   }
   if(GrenadesOnSpawn !="" && int(GrenadesOnSpawn)<9 && int(GrenadesOnSpawn)>=0)
   {
       default.NumGrenadesOnSpawn=Int(GrenadesOnSpawn);
       NumGrenadesOnSpawn = default.NumGrenadesOnSpawn;
   }
   if(EnableEnhancedNetcode !="" && (EnableEnhancedNetcode~="false" || EnableEnhancedNetcode~="True"))
   {
       default.bEnableEnhancedNetcode=(EnableEnhancedNetcode~="True");
       bEnhancedNetCodeEnabledAtStartOfMap=default.bEnableEnhancedNetcode;
       bEnableEnhancedNetcode = default.bEnableEnhancedNetCode;
   }
   if (suicideIntervalString != "")
   {
      default.SuicideInterval = Int(suicideIntervalString);
      SuicideInterval = default.SuicideInterval;
   }
   if(allowTeamRadar !="" && (allowTeamRadar~="False" || allowTeamRadar~="True"))
   {
       default.bAllowTeamRadar=(allowTeamRadar~="True");
       bAllowTeamRadar = default.bAllowTeamRadar;
   }
   if(allowTeamRadarMap !="" && (allowTeamRadarMap~="False" || allowTeamRadarMap~="True"))
   {
       default.bAllowTeamRadarMap=(allowTeamRadarMap~="True");
       bAllowTeamRadarMap = default.bAllowTeamRadarMap;
   }
   if(utcompmovement !="" && (utcompmovement~="False" || utcompmovement~="True"))
   {
       default.bKeepMomentumOnLanding=(utcompmovement~="True");
       bKeepMomentumOnLanding = default.bKeepMomentumOnLanding;
   }
   if(starthealth != "")
   {
       default.StartingHealth = int(starthealth);
       StartingHealth = default.StartingHealth;
   }
   if(startarmor != "")
   {
       default.StartingArmor = int(startarmor);
       StartingArmor = default.StartingArmor;
   }
   if(maxdodges != "")
   {
       default.MaxMultiDodges = int(maxdodges);
       MaxMultiDodges = default.MaxMultiDodges;
   }

}

function AutoDemoRecord()
{
    if(class'MutUTComp'.default.bEnableAutoDemorec)
    {
        ConsoleCommand("Demorec"@CreateAutoDemoRecName());
    }
    bDemoStarted=true;
}

function string CreateAutoDemoRecName()
{
    local string S;
    S=class'MutUTComp'.default.AutoDemoRecMask;
    S=Repl(S, "%p", CreatePlayerString());
    S=Repl(S, "%t", CreateTimeString());
    S=StripIllegalWindowsCharacters(S);
    return S;
}

function string CreatePlayerString()
{
    local controller C;
    local array<string> RedPlayerNames;
    local array<string> BluePlayerNames;
    local string ReturnString;
    local int i;

    for(C=Level.ControllerList; C!=None; C=C.NextController)
    {
        if(PlayerController(C)!=None && C.PlayerReplicationInfo!=None && !C.PlayerReplicationInfo.bOnlySpectator && C.PlayerReplicationInfo.PlayerName!="")
        {
            if(C.GetTeamNum()==1)
                BluePlayerNames[BluePlayerNames.Length]=C.PlayerReplicationInfo.PlayerName;
            else
                RedPlayerNames[RedPlayerNames.Length]=C.PlayerReplicationInfo.PlayerName;
        }
    }

    if(BluePlayerNames.Length>0 && RedPlayerNames.Length>0)
    {
         ReturnString=BluePlayerNames[0];
         for(i=1; i<BluePlayerNames.Length && i<4; i++)
         {
             ReturnString$="-"$BluePlayerNames[i];
         }
         ReturnString$="-vs-"$RedPlayerNames[0];
         for(i=1; i<RedPlayerNames.Length && i<4; i++)
         {
             ReturnString$="-"$RedPlayerNames[i];
         }
    }
    else if(RedPlayerNames.Length>0)
    {
        ReturnString=RedPlayerNames[0];
        for(i=1; i<RedPlayerNames.Length && i<8; i++)
        {
            ReturnString$="-vs-"$RedPlayerNames[i];
        }
    }
    else if(BluePlayerNames.Length>0)
    {
         ReturnString=BluePlayerNames[0];
         for(i=1; i<BluePlayerNames.Length && i<4; i++)
         {
             ReturnString$="-"$BluePlayerNames[i];
         }
         returnString$="-vs-EmptyTeam";
    }
    returnstring=Left(returnstring, 100);
    return ReturnString;
}

function GetServerDetails( out GameInfo.ServerResponseLine ServerState )
{
    local int i;
    super.GetServerDetails(ServerState);

	i = ServerState.ServerInfo.Length;
	ServerState.ServerInfo.Length = i+1;
	ServerState.ServerInfo[i].Key = FriendlyVersionPrefix;
	ServerState.ServerInfo[i].Value = FriendlyVersionName$" "$FriendlyVersionNumber;

    i++;
    ServerState.ServerInfo.Length = i+1;
	ServerState.ServerInfo[i].Key = "Enhanced Netcode";
	ServerState.ServerInfo[i].Value = string(bEnhancedNetCodeEnabledAtStartOfMap);

    i++;
    ServerState.ServerInfo.Length = i+1;
	ServerState.ServerInfo[i].Key = "Current Tick Rate";
	ServerState.ServerInfo[i].Value = ConsoleCommand("getcurrenttickrate");

    i++;
    ServerState.ServerInfo.Length = i+1;
	ServerState.ServerInfo[i].Key = "Max Tick Rate";
	ServerState.ServerInfo[i].Value = ConsoleCommand("getmaxtickrate");

    if(bFastWeaponSwitch)
    {
        i++;
        ServerState.ServerInfo.Length = i+1;
        ServerState.ServerInfo[i].Key = "Fast Weapon Switch";
        ServerState.ServerInfo[i].Value = "Enabled";
    }

    if(bKeepMomentumOnLanding)
    {
        i++;
        ServerState.ServerInfo.Length = i+1;
        ServerState.ServerInfo[i].Key = "Gliding Movement";
        ServerState.ServerInfo[i].Value = "Enabled";
    }

    if(bAllowTeamRadar)
    {
        i++;
        ServerState.ServerInfo.Length = i+1;
        ServerState.ServerInfo[i].Key = "Team Radar";
        ServerState.ServerInfo[i].Value = "Enabled";
    }
    if(bAllowTeamRadarMap)
    {
        i++;
        ServerState.ServerInfo.Length = i+1;
        ServerState.ServerInfo[i].Key = "Team Radar (HUD)";
        ServerState.ServerInfo[i].Value = "Enabled";
    }
    if(bEnableWarmup)
    {
        i++;
        ServerState.ServerInfo.Length = i+1;
        ServerState.ServerInfo[i].Key = "Warmup";
        ServerState.ServerInfo[i].Value = "Enabled";

        i++;
        ServerState.ServerInfo.Length = i+1;
        ServerState.ServerInfo[i].Key = "Warmup time";
        ServerState.ServerInfo[i].Value = string(WarmupTime);

        i++;
        ServerState.ServerInfo.Length = i+1;
        ServerState.ServerInfo[i].Key = "Warmup weapons mode";
        switch(EnableWarmupWeaponsMode)
        {
            case 3: ServerState.ServerInfo[i].Value = "ONS+TAM";
                break;
            case 2: ServerState.ServerInfo[i].Value = "TAM";
                break;
            case 1: ServerState.ServerInfo[i].Value = "UTComp (use weapons found in map)";
                break;
            case 0: ServerState.ServerInfo[i].Value = "None";
                break;
        }
    }
    if(bAllowColorWeapons)
    {
        i++;
        ServerState.ServerInfo.Length = i+1;
        ServerState.ServerInfo[i].Key = "Color weapons";
        ServerState.ServerInfo[i].Value = "Enabled";
    }
    if(bEnableEmoticons)
    {
        i++;
        ServerState.ServerInfo.Length = i+1;
        ServerState.ServerInfo[i].Key = "Emoticons";
        ServerState.ServerInfo[i].Value = "Enabled";
    }
}

function string CreateTimeString()
{
    local string hourdigits, minutedigits;

    if(Len(level.hour)==1)
        hourDigits="0"$Level.Hour;
    else
        hourDigits=Left(level.Hour, 2);
    if(len(level.minute)==1)
        minutedigits="0"$Level.Minute;
    else
        minutedigits=Left(Level.Minute, 2);

   return hourdigits$"-"$minutedigits;
}

simulated function string StripIllegalWindowsCharacters(string S)
{
   S=repl(S, ".", "-");
   S=repl(S, "*", "-");
   S=repl(S, ":", "-");
   S=repl(S, "|", "-");
   S=repl(S, "/", "-");
   S=repl(S, ";", "-");
   S=repl(S, "\\","-");
   S=repl(S, ">", "-");
   S=repl(S, "<", "-");
   S=repl(S, "+", "-");
   S=repl(S, " ", "-");
   S=repl(S, "?", "-");
   return S;
}

static function FillPlayInfo (PlayInfo PlayInfo)
{
    local int weight, security;
	PlayInfo.AddClass(Default.Class);

    security = 0;
    weight = 1;
    PlayInfo.AddSetting("UTComp Settings", "EnableBrightSkinsMode", "Brightskins Mode", security, weight, "Select", "0;Disabled;1;Epic Style;2;BrighterEpic Style;3;UTComp Style ");
    PlayInfo.AddSetting("UTComp Settings", "EnableHitSoundsMode", "Hitsounds Mode", security, weight, "Select", "0;Disabled;1;Line Of Sight;2;Everywhere");
    PlayInfo.AddSetting("UTComp Settings", "bEnableWarmup", "Enable Warmup", security, weight, "Check");
    PlayInfo.AddSetting("UTComp Settings", "WarmupTime", "Warmup Time", security, weight, "Text","0;0:1800",,False,False);
    PlayInfo.AddSetting("UTComp Settings", "EnableWarmupWeaponsMode", "0) none 1) utcomp 2) tam 3) ons+tam", security, weight, "Text","0;0:3",,False,False);
    PlayInfo.AddSetting("UTComp Settings", "bEnableDoubleDamage", "Enable Double Damage", security, weight, "Check");
    PlayInfo.AddSetting("UTComp Settings", "bEnableAutoDemoRec", "Enable Serverside Demo-Recording", security, weight, "Check");
    PlayInfo.AddSetting("UTComp Settings", "bEnableTeamOverlay", "Enable Team Overlay", security, weight, "Check");
    PlayInfo.AddSetting("UTComp Settings", "bEnablePowerupsOverlay", "Enable Powerups Overlay for spectators", security, weight, "Check");
    PlayInfo.AddSetting("UTComp Settings", "ServerMaxPlayers", "Voting Max Players",255, weight, "Text","2;0:32",,False,False);
    PlayInfo.AddSetting("UTComp Settings", "NumGrenadesOnSpawn", "Number of grenades on spawn",255, weight, "Text","2;0:32",,False,False);
    PlayInfo.AddSetting("UTComp Settings", "MaxMultiDodges", "Number of additional dodges",255, weight, "Text","4;0:9999",);
    PlayInfo.AddSetting("UTComp Settings", "SuicideInterval", "Minimum time between two suicides", security, weight, "Text", "0;0:1800",, False, False);
	PlayInfo.AddSetting("UTComp Settings", "bDisableCameraShake", "Disable Camera Shake", security, weight, "Check");
	PlayInfo.AddSetting("UTComp Settings", "bShowTeamScoresInServerBrowser", "Show team scores in server browser", security, weight, "Check");
	PlayInfo.AddSetting("UTComp Movement", "bAllowTerrainDodge", "Allow dodging off terrain", security, weight, "Check");
    
    weight++;
    PlayInfo.AddSetting("UTComp Settings", "bShowSpawnsDuringWarmup", "Show Spawns during Warmup", security, weight,"Check");
    PlayInfo.AddSetting("UTComp Settings", "bEnableEmoticons", "Enable Emoticons", security, weight,"Check");
    PlayInfo.AddSetting("UTComp Settings", "bSpectatorVoiceChat", "Spectator voice chat", security, weight,"Check");
    PlayInfo.AddSetting("UTComp Settings", "bInstantLeaveLogout", "Remove leaving players instantly", security, weight,"Check"); // LEAVE-LOGOUT
    PlayInfo.AddSetting("UTComp Settings", "bFastWeaponSwitch", "Fast weapon switch", security, weight,"Check");
    PlayInfo.AddSetting("UTComp Settings", "bAllowColorWeapons", "Enable color weapons", security, weight,"Check");
    PlayInfo.AddSetting("UTComp Settings", "bNoTeamBoosting", "Teammates can't knock you around with weapons", security, weight,"Check");
    PlayInfo.AddSetting("UTComp Settings", "bNoTeamBoostingVehicles", "Teammates can't knock you around in a vehicle", security, weight,"Check");
    PlayInfo.AddSetting("UTComp Settings", "bChargedWeaponsNoSpawnProtection", "Disable spawn protection during weapon charging", security, weight,"Check");
    PlayInfo.AddSetting("UTComp Settings", "bLimitTaunts", "Limit the number of voice taunts allowed", security, weight,"Check");
    PlayInfo.AddSetting("UTComp Settings", "TauntCount", "Number of voice taunts allowed", security, weight, "Text","0;0:999",,False,False);
    PlayInfo.AddSetting("UTComp Settings", "bAllowTeamRadar", "Allow players to use 3D view team radar", security, weight,"Check");
    PlayInfo.AddSetting("UTComp Settings", "TeamRadarCullDistance", "Cull distance of team radar", security, weight, "Text", "0;0:100000",, False, False);
    PlayInfo.AddSetting("UTComp Settings", "bAllowTeamRadarMap", "Allow players to use minimap or HUD team radar", security, weight,"Check");
    PlayInfo.AddSetting("UTComp Settings", "StartingHealth", "Starting health of players", security, weight, "Text", "0;0:199",, False, False);
    PlayInfo.AddSetting("UTComp Settings", "StartingArmor", "Starting armor of players", security, weight, "Text", "0;0:150",, False, False);
    PlayInfo.AddSetting("UTComp Settings", "bUseLinkMesh", "Use linkmesh logic for vehicle netcode collision", security, weight,"Check");

    weight++;
    PlayInfo.AddSetting("UTComp NewNet", "bEnableEnhancedNetcode", "Enable Enhanced Netcode", security, weight, "Check");
    PlayInfo.AddSetting("UTComp NewNet", "NewNetUpdateFrequency", "NewNet Update Frequency (1)", security, weight, "Text","0;0:1000",,False,False);
    PlayInfo.AddSetting("UTComp NewNet", "PingTweenTime", "NewNet Ping Tween Time (3.0)", security, weight, "Text","0;0.0:1000",,False,False);
    PlayInfo.AddSetting("UTComp NewNet", "PawnCollisionHistoryLength", "NewNet Pawn Collision History Length (0.35)", security, weight, "Text","0;0.0:1000",,False,False);
    PlayInfo.AddSetting("UTComp NewNet", "bLimitLinkBeamTraces", "Limit Link Beam Lag-Comp Traces", security, weight, "Check");
    PlayInfo.AddSetting("UTComp NewNet", "LinkBeamTraceInterval", "Link Beam Lag-Comp Trace Interval (0.020)", security, weight, "Text","0;0.0:1.0",,False,False);
    PlayInfo.AddSetting("UTComp NewNet", "bSinglePassTimeTravelTrace", "Single-Pass Lag-Comp Traces", security, weight, "Check");
    PlayInfo.AddSetting("UTComp NewNet", "bNativeCopyTraces", "Native Lag-Comp Player Traces", security, weight, "Check"); // NATIVE-COPY-TRACE
    PlayInfo.AddSetting("UTComp NewNet", "bPushedFireStartGrace", "Push Grace", security, weight, "Check"); // PUSH-GRACE
    PlayInfo.AddSetting("UTComp NewNet", "bClientLinkBeamHits", "Link Beam Client Aim", security, weight, "Check"); // LINK-AIM
    PlayInfo.AddSetting("UTComp NewNet", "VehicleUpdateMode", "Vehicle Update Rate", security, weight, "Select", "0;Off (stock);1;Move rate, stock while firing;2;Move rate");
    PlayInfo.AddSetting("UTComp NewNet", "SpectatorUpdateRate", "Spectator Update Rate", security, weight, "Select", "0;Off (stock);50;50 per second;20;20 per second;10;10 per second");
    PlayInfo.AddSetting("UTComp NewNet", "SpectatorCameraRate", "Spectator Camera Rate", security, weight, "Select", "0;Off (stock);20;20 per second;10;10 per second"); // SPEC-CAM
    PlayInfo.AddSetting("UTComp NewNet", "MinNetSpeed", "Minimum NetSpeed for Clients",255, weight, "Text","0;0:100000000",);
    PlayInfo.AddSetting("UTComp NewNet", "MaxNetSpeed", "Maximum NetSpeed for Clients",255, weight, "Text","0;0:100000000",);

    weight++;
    PlayInfo.AddSetting("UTComp ONS", "NodeIsolateBonusPct", "Power Node Isolate Bonus Pct (20)", security, weight, "Text","0;0:1000",,False,False);
    PlayInfo.AddSetting("UTComp ONS", "VehicleHealScore", "Vehicle Heal Score (200)", security, weight, "Text","0;0:1000",,False,False);
    PlayInfo.AddSetting("UTComp ONS", "VehicleDamagePoints", "Vehicle Damage Points (400)", security, weight, "Text","0;0:1000",,False,False);
    PlayInfo.AddSetting("UTComp ONS", "PowerCoreScore", "Power Core Score (10)", security, weight, "Text","0;0:1000",,False,False);
    PlayInfo.AddSetting("UTComp ONS", "PowerNodeScore", "Power Node Score (5)", security, weight, "Text","0;0:1000",,False,False);
    PlayInfo.AddSetting("UTComp ONS", "NodeHealBonusPct", "Node Heal Bonus Pct (60)", security, weight, "Text","0;0.0:1000",,False,False);
    PlayInfo.AddSetting("UTComp ONS", "bNodeHealBonusForLockedNodes", "Receive Node Heal Bonus For Locked Nodes", security, weight,"Check");
    PlayInfo.AddSetting("UTComp ONS", "bNodeHealBonusForConstructor", "Player That Started Node Receives Node Heal Bonus", security, weight,"Check");

    weight++;
    PlayInfo.AddSetting("UTComp Movement", "bKeepMomentumOnLanding", "UTComp style gliding movement", security, weight,"Check");
    PlayInfo.AddSetting("UTComp Movement", "NetMoveDelta", "How often clients send move updates (default 0.011)", security, weight, "Text","0.011;0.001:0.022",,False,False);
    PlayInfo.AddSetting("UTComp Movement", "MaxSavedMoves", "Max saved moves for warp fix (default 300)", security, weight, "Text","300;100:750",,False,False);
    PlayInfo.AddSetting("UTComp Movement", "bTrimSavedMoves", "Trim saved moves instead of clearing", security, weight, "Check"); // MOVE-TRIM
    PlayInfo.AddSetting("UTComp Movement", "bMergeMoves", "High FPS move merging", security, weight, "Check"); // MOVE-MERGE
    PlayInfo.AddSetting("UTComp Movement", "MaxResponseTime", "delay for client move update (default 0.125)", security, weight, "Text","0.125;0.001:0.250",,False,False);
    PlayInfo.AddSetting("UTComp Movement", "bMoveErrorAccumFix", "use move accum fix (default false)", security, weight, "Check");
    PlayInfo.AddSetting("UTComp Movement", "MoveErrorAccumFixValue", "move accum fix value (default 0.009)", security, weight, "Text", "0.009:0.001:0.018",,false, false);
    PlayInfo.AddSetting("UTComp Movement", "SlopeClearance", "Steep slope clearance (default 0.1, 0 = off)", security, weight, "Text","0.1;0.0:1.0",,False,False);

    weight++;
    PlayInfo.AddSetting("UTComp Voting", "bEnableVoting", "Enable Voting", security, weight, "Check");
    PlayInfo.AddSetting("UTComp Voting", "bEnableBrightskinsVoting", "Allow players to vote on Brightskins settings", security, weight,"Check");
    PlayInfo.AddSetting("UTComp Voting", "bEnableWarmupVoting", "Allow players to vote on Warmup setting", security, weight,"Check");
    PlayInfo.AddSetting("UTComp Voting", "bEnableHitsoundsVoting", "Allow players to vote on Hitsounds settings", security, weight,"Check");
    PlayInfo.AddSetting("UTComp Voting", "bEnableTeamOverlayVoting", "Allow players to vote on team overlay setting", security, weight,"Check");
    PlayInfo.AddSetting("UTComp Voting", "bEnablePowerupsOverlayVoting", "Allow players to vote on powerups overlay setting", security, weight,"Check");
    PlayInfo.AddSetting("UTComp Voting", "bEnableEnhancedNetcodeVoting", "Allow players to vote on enhanced netcode setting", security, weight,"Check");
    PlayInfo.AddSetting("UTComp Voting", "bEnableMapVoting", "Allow players to vote for map changes", security, weight,"Check");

    PlayInfo.PopClass();
    super.FillPlayInfo(PlayInfo);
}

static event string GetDescriptionText(string PropName)
{
	switch (PropName)
	{
		case "bEnableWarmup": return "Check this to enable Warmup.";
		case "bEnableDoubleDamage": return "Check this to enable the double damage.";
	    case "EnableBrightSkinsMode": return "Sets the server-forced brightskins mode.";
	    case "EnableHitSoundsMode": return "Sets the server-Forced hitsound mode.";
	    case "bEnableAutoDemoRec": return "Check this to enable a recording of every map, beginning as warmup ends.";
        case "ServerMaxPlayers": return "Set this to the maximum number of players you wish for to allow a client to vote for.";
        case "NumGrenadesOnSpawn": return "Set this to the number of Assault Rifle grenades you wish a player to spawn with.";
        case "MaxMultiDodges": return "Additional dodges players can perform without landing.";
        case "bEnableTeamOverlay": return "Check this to enable the team overlay.";
        case "bEnablePowerupsOverlay": return "Check this to enable the powerups overlay for spectators.";
        case "bEnableEnhancedNetcode": return "Rewinds other players to where the shooter saw them when checking hits, so hits register properly at higher pings. Players can still turn it off for themselves in the UTComp menu. Changes apply from the next map. (default on)";
        case "bEnableVoting": return "Check this to enable voting.";
        case "bEnableBrightSkinsVoting": return "Check this to enable voting for brightskins.";
        case "bEnablehitsoundsVoting": return "Check this to enable voting for hitsounds.";
        case "bEnableTeamOverlayVoting": return "Check this to enable voting for Team Overlay.";
        case "bEnablePowerupsOverlayVoting": return "Check this to enable voting for powerups overlay for spectators.";
        case "bEnableEnhancedNetcodeVoting": return "Check this to enable voting for Enhanced Netcode.";
        case "bEnableWarmupVoting": return "Check this to enable voting for Warmup.";
        case "bEnableMapVoting": return "Check this to enable voting for Maps.";
        case "WarmupTime": return "Time for warmup. Set this to 0 for unlimited, otherwise it is the time in seconds.";
        case "EnableWarmupWeaponsMode": return "Warmup weapon mode: 0) none 1) utcomp 2) tam 3) ons+tam";
        case "MinNetSpeed": return "Lowest netspeed (bytes per second) clients may use; lower client settings are raised to this. Keep this high to stop ignorant players from setting their netspeed too low, resulting in packet loss-like symptoms. (default 10000)";
        case "MaxNetSpeed": return "Highest netspeed (bytes per second) clients may use; higher client settings are lowered to this. The server's MaxClientRate / MaxInternetClientRate still caps it, so higher values have no effect. (default 100000000)";
        case "SuicideInterval": return "Minimum time between two suicides";
        case "bShowSpawnsDuringWarmup": return "Show spawn points during warmup by spawning dummies on every one of them";
        case "bEnableEmoticons": return "Enable emoticons";
        case "bSpectatorVoiceChat": return "Stock UT2004 keeps anyone who connects as a spectator out of voice chat. With this on, spectators join the Public channel and talk on it, and coaches (SpecLockRed/SpecLockBlue) also join their team's channel and talk on that. Spectators also get the talk meter and talker portraits on their HUD, and their speech menu key opens a voice chat menu. Changes apply from the next map. (default off)";
        case "bInstantLeaveLogout": return "When a player leaves with Disconnect, Reconnect, Exit or Quit, they are removed from the game as soon as the server hears they are leaving: their pawn dies as in a normal disconnect, the 'left the server' message shows, and their scoreboard entry, slot and name are freed. Off: they stay in the game for up to 5 seconds while the engine waits for their connection to close. Changes apply from the next map. (default on)"; // LEAVE-LOGOUT
        case "bFastWeaponSwitch": return "Enable UT2003 style fast weapon switch";
        case "bAllowColorWeapons": return "Enable color weapons";
        case "bNoTeamBoosting": return "Teammates can't knock you around with weapons";
        case "bNoTeamBoostingVehicles": return "Teammates can't knock you around in a vehicle";
        case "bChargedWeaponsNoSpawnProtection": return "Disable spawn protection during weapon charging";
        case "bLimitTaunts": return "Limit the number of voice taunts allowed";
        case "TauntCount": return "Number of voice taunts allowed";
        case "bAllowTeamRadar": return "Allow players to use team radar";
        case "TeamRadarCullDistance": return "Cull distance of team radar";
        case "bAllowTeamRadarMap": return "Allow players to use minimap team radar";
		case "bDisableCameraShake": return "Disable camera shake effects";
		case "bShowTeamScoresInServerBrowser": return "Check this to show team scores in the server browser";
		case "bAllowTerrainDodge": return "Allow players to dodge off terrain.";

        case "NewNetUpdateFrequency": return "How many times per second the server re-checks each player's NewNet ping helper for changes. The helper has nothing that changes and its ping messages are sent immediately regardless, so this doesn't affect hit detection or ping; higher values only cost server CPU. 0 uses the default. (default 1)";
        case "PingTweenTime": return "Seconds between each client's ping measurements. Lower values follow ping changes faster, at the cost of one small message per client each time. The measured ping only times the client's own predicted projectiles; server hit detection doesn't use it. 0 uses the default. (default 3.0)";
        case "PawnCollisionHistoryLength": return "Seconds of position history the server keeps per player for rewinding hits. Shooters with more ping than this (0.35 = 350 ms) are only compensated up to this amount. Higher values cost a little memory and CPU per player. (default 0.35)";
        case "bLimitLinkBeamTraces": return "Between hits, the link beam reuses its last lag-compensated trace for up to the trace interval instead of tracing every server tick. Hits always get a fresh trace. (default off)";
        case "LinkBeamTraceInterval": return "Seconds between lag-compensated link beam traces between hits. Higher saves more CPU; lower keeps linking and other players' view of the beam closer to every tick. (default 0.020)";
        case "bNativeCopyTraces": return "Tests rewound players on foot with a direct engine check instead of moving each one into place with collision on for every lag-compensated trace. Same hits; saves most of the per-shot engine work for players on foot. Vehicles are unaffected. (default on)"; // NATIVE-COPY-TRACE
        case "bSinglePassTimeTravelTrace": return "Finds lag-compensated hits with one engine trace instead of two, saving a trace per shot and per projectile catch-up step. Same hits; hit locations on rewound players can differ only in the last decimal places. (default off)";
        case "bPushedFireStartGrace": return "A shot fired just as an enemy's hit pushes you still starts where you were on your screen, instead of from where the push already moved you on the server, so trades where both shots hit register for both players. Off: such shots fire from the pushed position and often miss. Applies to shock, super shock, lightning gun, classic sniper, rockets and flak, and the link beam when Link Beam Client Aim is on. (default on)"; // PUSH-GRACE
        case "bClientLinkBeamHits": return "Link beam damage follows the aim and position you had on your screen when each hit happened, instead of the server's slightly older copy of your view. Fixes the beam trailing strafing targets and the first hit after a flick. Turn on Limit Link Beam Lag-Comp Traces with it: then each hit's trace replaces a tick trace, otherwise each hit costs one extra lag-compensated trace. Off: the server aims each hit itself. (default on)"; // LINK-AIM
        case "VehicleUpdateMode": return "How often players in vehicles send their controls and aim to the server. Off is stock: drivers send every frame (about 20 KB/s at 460 FPS) and passengers every second frame (about 14 KB/s). The move rate modes send at the NetMoveDelta rate, about 4-5 KB/s, and immediately whenever a fire button changes, or for drivers throttle, steering, jump or crouch, and for passengers crouch. 'Stock while firing' keeps the stock rate while a fire button is held, so held fire aims exactly as with Off. 'Move rate' keeps the lower rate while firing too, so shots fired while turning use aim up to one NetMoveDelta older. (default off)";
        case "SpectatorUpdateRate": return "How often spectators send their camera to the server while it is still: watching, following a player, or waiting for the match. Stock sends every second frame, about 13 KB/s at 460 FPS; 50, 20 and 10 per second are about 3, 1.5 and 1 KB/s. Stock already keeps only the newest of these moves, so the only effect is that the server gets the spectator's view a little later, which it only uses to pick what is in view when spectating from behind. A spectator flying the camera keeps the stock rate. (default off)";
        case "SpectatorCameraRate": return "How often the server works out the camera of each spectator, and of each dead player waiting to respawn, when they watch a player or vehicle. The server only uses it to pick what to send them; their screen is drawn from their own camera either way. Stock works it out every server tick, which for a vehicle in behind view costs two collision traces; 20 or 10 per second save most of that. In between, the server moves the last camera along with the player being watched, so after the watched view turns, something that only the new camera angle reveals can show up to 1/20 or 1/10 s later for the spectator. Players who are alive see no difference. (default off)"; // SPEC-CAM
        
        case "NodeIsolateBonusPct": return "Power Node Isolate Bonus Pct (20)";
        case "VehicleHealScore": return "Vehicle Heal Score (200)";
        case "VehicleDamagePoints": return "Vehicle Damage Points (400)";
        case "PowerCoreScore": return "Power Core Score (10)";
        case "PowerNodeScore": return "Power Node Score (5)";
        case "NodeHealBonusPct": return "Node Heal Bonus Pct (60)";
        case "bNodeHealBonusForLockedNodes": return "Receive Node Heal Bonus For Locked Nodes";
        case "bNodeHealBonusForConstructor": return "Player That Started Node Receives Node Heal Bonus";

        case "bKeepMomentumOnLanding": return "UTComp style gliding movement";
        case "NetMoveDelta": return "How often clients send move updates, lower is faster (default 0.011)";
        case "MaxSavedMoves": return "Maximum saved moves for warping fix (default 300)";
        case "bTrimSavedMoves": return "When a client's move history reaches Max saved moves, only its oldest moves are dropped, so the server's next position check still finds its move and nothing snaps. Off: the whole history is cleared, and the player snaps back and forward (rubber banding) at very high FPS and ping. No difference while the history stays under the limit. (default on)"; // MOVE-TRIM
        case "bMergeMoves": return "Fixes uneven movement at high FPS on big maps: air control that stops working along one axis, staircased air strafing, and sliding after letting go of the keys. Stock clients already merge their frames into one physics step per NetMoveDelta (about 12 ms) while running with keys held; this also merges them in the air and while stopping or standing. Players then move like an 85 FPS client in those states; the camera still updates every frame. Jumps, dodges and landings are never merged. Airborne clients also send about 83 moves a second instead of half their FPS, which saves server CPU and upload. Does not help offline or the listen server host. (default on)"; // MOVE-MERGE
        case "MaxResponseTime": return "server delay for client move update before setting position (default 0.125)";
        case "bMoveErrorAccumFix": return "use server define movement accumulation (default false)";
        case "MoveErrorAccumFixValue": return "server defined movement accumulation value (default 0.009)";
        case "SlopeClearance": return "Keeps players this far (uu) off steep ramps and terrain they slide on, so high FPS can't sink them in (stuck on BSP/meshes, falling through terrain). Larger gaps let air control work next to slopes at very high FPS. 0 disables. (default 0.1)";
        case "StartingHealth": return "Starting health of players (100)";
        case "StartingArmor": return "Starting armor of players (0)";
        case "bUseLinkMesh": return "Use linkmesh logic for vehicle netcode (true)";
    }
	return Super.GetDescriptionText(PropName);
}

function bool ReplaceWith(actor Other, string aClassName)
{
	local Actor A;
	local class<Actor> aClass;

	if ( aClassName == "" )
		return true;

	aClass = class<Actor>(DynamicLoadObject(aClassName, class'Class'));
	if ( aClass != None )
		A = Spawn(aClass,Other.Owner,Other.tag,Other.Location, Other.Rotation);
	if ( Other.IsA('Pickup') )
	{
		if ( Pickup(Other).MyMarker != None )
		{
			Pickup(Other).MyMarker.markedItem = Pickup(A);
			if ( Pickup(A) != None )
			{
				Pickup(A).MyMarker = Pickup(Other).MyMarker;
				A.SetLocation(A.Location
					+ (A.CollisionHeight - Other.CollisionHeight) * vect(0,0,1));
			}
			Pickup(Other).MyMarker = None;
		}
		else if ( A.IsA('Pickup') && !A.IsA('WeaponPickup') )
			Pickup(A).Respawntime = 0.0;
	}
	if ( A != None )
	{
		A.event = Other.event;
		A.tag = Other.tag;
		return true;
	}
	return false;
}

function string GetInventoryClassOverride(string InventoryClassName)
{
    local int x;

    if(bEnhancedNetCodeEnabledAtStartOfMap)
    {
        for(x=0; x<ArrayCount(WeaponClassNames); x++)
           if(InventoryClassName ~= WeaponClassNames[x])
               return string(WeaponClasses[x]);
    }
    else
    {
         for(x=0; x<ArrayCount(WeaponClassNames); x++)
           if(InventoryClassName ~= WeaponClassNames[x])
               return string(WeaponClassesUTComp[x]);
    }

    if ( NextMutator != None )
		return NextMutator.GetInventoryClassOverride(InventoryClassName);

	return InventoryClassName;
}

/*
 fix for netcode not working in second round in assault and ons game modes
 reset is called bewteen rounds, clean up timestamp pawn and controller and recreate 
 ONS and AS round end code calls 

    for(C = Level.ControllerList;C != None; C = C.NextController)
    {
        ...
        C.RoundHasEnded();
    }

   RoundHasEnded in Timestamp_Controller breaks the timestamp mechanism.  
   
   For whatever reason (engine bug?) we cannot override RoundHasEnded() function in 
   Timestamp_Controller.  It never gets called, instead the base method gets called 
   which unpossesses the pawn and destroys itself.  Not good.  Since we can't override 
   RoundHasEnded, we fix what gets broken in the Reset() function that gets called for
   all actors (including this mutator) during round changes. 
*/

function Reset()
{
    local Controller C;
    local UTComp_ONSPlayerReplicationInfo ONSInfo;
    local int i;

    // remove all Timestamp_pawn from clients
    for(C = Level.ControllerList;C != None;C = C.NextController)
    {
        if(BS_xPlayer(C) != None)
            BS_xPlayer(C).ClientResetNetcode();
    }

    // delete these server side, they get recreated in Tick
    if(countercontroller != None)
    {
        if(countercontroller.Pawn != None)
        {
            countercontroller.Pawn.Unpossessed();
            countercontroller.Pawn.Destroy();
            countercontroller.Pawn = None;
        }

        countercontroller.Destroy();
        countercontroller = None;
    }

    // fix for vehicle list not updating between rounds on ONS randomizers
    foreach DynamicActors(class'UTComp_ONSPlayerReplicationInfo', ONSInfo)
    {
        //reset server values
        if(ONSInfo != None)
        {
            ONSInfo.ServerVSpawnList.Length = 0;
            ONSInfo.ClientVSpawnList.Length = 0;
        }

        //reset client values
        ONSInfo.ClientResetLists();
    }

    // this all needs reset for randomizers that change all the nodes around
    if(ONSGameRules != none)
    {
        // clear out all node monitors
        for(i=0;i<ONSGameRules.NodeMonitors.Length;i++)
        {
            if(ONSGameRules.NodeMonitors[i] != None)
            {
                ONSGameRules.NodeMonitors[i].Master = None;
                ONSGameRules.NodeMonitors[i].Tag = '';
                ONSGameRules.NodeMonitors[i].Destroy();
                ONSGameRules.NodeMonitors[i] = None;
            }
        }        
        ONSGameRules.NodeMonitors.Length = 0;

        //clear out all vehicle spawn monitors
        for(i=0;i<ONSGameRules.VehicleSpawnMonitors.Length;i++)
        {
            if(ONSGameRules.VehicleSpawnMonitors[i] != None)
            {
                ONSGameRules.VehicleSpawnMonitors[i].GRIMaster = None;
                ONSGameRules.VehicleSpawnMonitors[i].Tag = '';
                ONSGameRules.VehicleSpawnMonitors[i].Destroy();
                ONSGameRules.VehicleSpawnMonitors[i] = None;
            }
        }
        ONSGameRules.VehicleSpawnMonitors.Length = 0;

        // re-initialize ons game rules
        ONSGameRules.OPInitialise();

    }
}

// provide hook for derived classes
function WarmupEnded()
{
}

// use special gamestats for ons gametype 
// to record node stuff for scoreboard
function InitStatsOverride()
{
    local string GameStatsClass;

    if(Level.Game.IsA('ONSOnslaughtGame') && bUseUTCompStats)
    {
        GameStatsClass = string(class'UTComp_GameStats');
        log("overriding stats class, using "$GameStatsClass);
        OriginalStatsClass = Level.Game.GameStatsClass;
        Level.Game.GameStatsClass = GameStatsClass;
    }
}

defaultproperties
{
     FriendlyName="Wicked Sick UTComp V35"
     FriendlyVersionPrefix="UTComp Version"
     FriendlyVersionName="Wicked Sick"
     FriendlyVersionNumber="V35"
     Description="A mutator for warmup, brightskins, hitsounds, enhanced netcode, adjustable player scoring and various other features."
     bNetTemporary=True
     bAlwaysRelevant=True
     RemoteRole=ROLE_SimulatedProxy
     bAddToServerPackages=True

     bEnableVoting=False
     bEnableBrightskinsVoting=True
     bEnableHitsoundsVoting=True
     bEnableWarmupVoting=True
     bEnableTeamOverlayVoting=True
     bEnablePowerupsOverlayVoting=True
     bEnableMapVoting=True
     bEnableGametypeVoting=True
     VotingPercentRequired=51.000000
     VotingTimeLimit=30.000000
     benableDoubleDamage=True
     EnableBrightSkinsMode=3
     bEnableClanSkins=True
     bEnablePowerupsOverlay=True
     EnableHitSoundsMode=2
     
     bEnableWarmup=True
     WarmupClass=class'UTComp_Warmup'
     WarmupReadyPercentRequired=100.000000
     bEnableWeaponStats=True
     bEnablePowerupStats=True

     bShowTeamScoresInServerBrowser=True
     ServerMaxPlayers=32
     AlwaysUseThisMutator(0)="MutUTComp"
     AutoDemoRecMask="%d-(%t)-%m-%p"
     EnableWarmupWeaponsMode=1
     WarmupHealth=199

     VotingGametype(0)=(GametypeOptions="?game=XGame.xDeathMatch?timelimit=15?minplayers=0?goalscore=0?Mutator=XWeapons.MutNoSuperWeapon,XGame.MutNoAdrenaline?weaponstay=false?DoubleDamage=false?GrenadesOnSpawn=4?TimedOverTimeLength=0",GametypeName="1v1")
     VotingGametype(1)=(GametypeOptions="?game=XGame.xDeathMatch?timelimit=15?minplayers=0?goalscore=50?weaponstay=True?DoubleDamage=True?GrenadesOnSpawn=4?TimedOverTimeLength=0",GametypeName="FFA")
     VotingGametype(2)=(GametypeOptions="?game=XGame.xTeamGame?timelimit=20?goalscore=0?minplayers=0?Mutator=XWeapons.MutNoSuperWeapon?FriendlyfireScale=1.00?weaponstay=False?DoubleDamage=True?GrenadesOnSpawn=1?TimedOverTimeLength=5",GametypeName="Team Deathmatch")
     VotingGametype(3)=(GametypeOptions="?game=XGame.xCTFGame?timelimit=20?goalscore=0?minplayers=0?mutator=XGame.MutNoAdrenaline,XWeapons.MutNoSuperWeapon?friendlyfirescale=0?weaponstay=true?DoubleDamage=True?GrenadesOnSpawn=4?TimedOverTimeLength=0",GametypeName="Capture the Flag")
     VotingGametype(4)=(GametypeOptions="?game=Onslaught.ONSOnslaughtGame?timelimit=20?goalscore=1?mutator=XWeapons.MutNoSuperWeapon?minplayers=0?friendlyfirescale=0?weaponstay=True?DoubleDamage=True?GrenadesOnSpawn=4?TimedOverTimeLength=0",GametypeName="Onslaught")
     VotingGametype(5)=(GametypeOptions="?game=WSUTComp.UTComp_ClanArena?goalscore=7?TimeLimit=2?FriendlyFireScale=0?GrenadesOnSpawn=4?TimedOverTimeLength=0",GametypeName="Clan Arena")     
     VotingGametype(6)=(GametypeOptions="?game=UT2k4Assault.ASGameInfo?timelimit=20?goalscore=1?FriendlyFireScale=0,WeaponStay=True?mutator=XWeapons.MutNoSuperWeapon?DoubleDamage=True?GrenadesOnSpawn=4?TimedOverTimeLength=0",GametypeName="Assault")
     VotingGametype(7)=(GametypeOptions="?game=XGame.xDoubleDom?timelimit=20?goalscore=0?FriendlyFireScale=0,WeaponStay=true?mutator=XWeapons.MutNoSuperWeapon?DoubleDamage=true?GrenadesOnSpawn=4?TimedOverTimeLength=0",GametypeName="Double Domination")
     VotingGametype(8)=(GametypeOptions="?game=XGame.xBombingRun?timelimit=20?goalscore=0?FriendlyFireScale=0,WeaponStay=True?mutator=XWeapons.MutNoSuperWeapon?DoubleDamage=True?GrenadesOnSpawn=4?TimedOverTimeLength=0",GametypeName="Bombing Run")

     MinNetSpeed=10000
     MaxNetSpeed=100000000

     //ONS
     NodeIsolateBonusPct=20
     VehicleHealScore=200
     VehicleDamagePoints=400
     PowerCoreScore=10
     PowerNodeScore=5
     NodeHealBonusPct=60
     bNodeHealBonusForLockedNodes=false
     bNodeHealBonusForConstructor=false
     bDebugLogging = false


     NewNetUpdateFrequency=1
     PingTweenTime=3.0

     bEnableAdvancedVotingOptions=True
     bForceMapVoteMatchPrefix=True
     TimedOverTimeLength=300
     bEnableTimedOvertimeVoting=True
     NumGrenadesOnSpawn=4
     bEnableEnhancedNetCode=true
     bEnableEnhancedNetCodeVoting=false
     PawnCollisionHistoryLength=0.35
     bLimitLinkBeamTraces=False
     LinkBeamTraceInterval=0.020
     bSinglePassTimeTravelTrace=false
     bNativeCopyTraces=True // NATIVE-COPY-TRACE
     // PUSH-GRACE
     bPushedFireStartGrace=true
     bClientLinkBeamHits=true // LINK-AIM
     VehicleUpdateMode=0
     SpectatorUpdateRate=0
     SpectatorCameraRate=0 // SPEC-CAM
     bSpectatorVoiceChat=False
     // LEAVE-LOGOUT
     bInstantLeaveLogout=True

     //original weapons
     WeaponClassNames(0)="XWeapons.ShockRifle"
     WeaponClassNames(1)="XWeapons.LinkGun"
     WeaponClassNames(2)="XWeapons.MiniGun"
     WeaponClassNames(3)="XWeapons.FlakCannon"
     WeaponClassNames(4)="XWeapons.RocketLauncher"
     WeaponClassNames(5)="XWeapons.SniperRifle"
     WeaponClassNames(6)="XWeapons.BioRifle"
     WeaponClassNames(7)="XWeapons.AssaultRifle"
     WeaponClassNames(8)="UTClassic.ClassicSniperRifle"
     WeaponClassNames(9)="Onslaught.ONSAVRiL"
     WeaponClassNames(10)="Onslaught.ONSMineLayer"
     WeaponClassNames(11)="Onslaught.ONSGrenadeLauncher"
     WeaponClassNames(12)="XWeapons.SuperShockRifle"
     ReplacedWeaponClasses(0)=Class'XWeapons.ShockRifle'
     ReplacedWeaponClasses(1)=Class'XWeapons.LinkGun'
     ReplacedWeaponClasses(2)=Class'XWeapons.Minigun'
     ReplacedWeaponClasses(3)=Class'XWeapons.FlakCannon'
     ReplacedWeaponClasses(4)=Class'XWeapons.RocketLauncher'
     ReplacedWeaponClasses(5)=Class'XWeapons.SniperRifle'
     ReplacedWeaponClasses(6)=Class'XWeapons.BioRifle'
     ReplacedWeaponClasses(7)=Class'XWeapons.AssaultRifle'
     ReplacedWeaponClasses(8)=Class'UTClassic.ClassicSniperRifle'
     ReplacedWeaponClasses(9)=Class'Onslaught.ONSAVRiL'
     ReplacedWeaponClasses(10)=Class'Onslaught.ONSMineLayer'
     ReplacedWeaponClasses(11)=Class'Onslaught.ONSGrenadeLauncher'
     ReplacedWeaponClasses(12)=Class'XWeapons.SuperShockRifle'
     ReplacedWeaponPickupClasses(0)=Class'XWeapons.ShockRiflePickup'
     ReplacedWeaponPickupClasses(1)=Class'XWeapons.LinkGunPickup'
     ReplacedWeaponPickupClasses(2)=Class'XWeapons.MinigunPickup'
     ReplacedWeaponPickupClasses(3)=Class'XWeapons.FlakCannonPickup'
     ReplacedWeaponPickupClasses(4)=Class'XWeapons.RocketLauncherPickup'
     ReplacedWeaponPickupClasses(5)=Class'XWeapons.SniperRiflePickup'
     ReplacedWeaponPickupClasses(6)=Class'XWeapons.BioRiflePickup'
     ReplacedWeaponPickupClasses(7)=Class'XWeapons.AssaultRiflePickup'
     ReplacedWeaponPickupClasses(8)=Class'UTClassic.ClassicSniperRiflePickup'
     ReplacedWeaponPickupClasses(9)=Class'Onslaught.ONSAVRiLPickup'
     ReplacedWeaponPickupClasses(10)=Class'Onslaught.ONSMineLayerPickup'
     ReplacedWeaponPickupClasses(11)=Class'Onslaught.ONSGrenadePickup'
     ReplacedWeaponPickupClasses(12)=Class'XWeapons.SuperShockRiflePickup'

     // replaced NewNet classes
     WeaponClasses(0)=Class'NewNet_ShockRifle'
     WeaponClasses(1)=Class'NewNet_LinkGun'
     WeaponClasses(2)=Class'NewNet_MiniGun'
     WeaponClasses(3)=Class'NewNet_FlakCannon'
     WeaponClasses(4)=Class'NewNet_RocketLauncher'
     WeaponClasses(5)=Class'NewNet_SniperRifle'
     WeaponClasses(6)=Class'NewNet_BioRifle'
     WeaponClasses(7)=Class'NewNet_AssaultRifle'
     WeaponClasses(8)=Class'NewNet_ClassicSniperRifle'
     WeaponClasses(9)=Class'NewNet_ONSAVRiL'
     WeaponClasses(10)=Class'NewNet_ONSMineLayer'
     WeaponClasses(11)=Class'NewNet_ONSGrenadeLauncher'
     WeaponClasses(12)=Class'NewNet_SuperShockRifle'
     WeaponPickupClasses(0)=Class'NewNet_ShockRiflePickup'
     WeaponPickupClasses(1)=Class'NewNet_LinkGunPickup'
     WeaponPickupClasses(2)=Class'NewNet_MiniGunPickup'
     WeaponPickupClasses(3)=Class'NewNet_FlakCannonPickup'
     WeaponPickupClasses(4)=Class'NewNet_RocketLauncherPickup'
     WeaponPickupClasses(5)=Class'NewNet_SniperRiflePickup'
     WeaponPickupClasses(6)=Class'NewNet_BioRiflePickup'
     WeaponPickupClasses(7)=Class'NewNet_AssaultRiflePickup'
     WeaponPickupClasses(8)=Class'NewNet_ClassicSniperRiflePickup'
     WeaponPickupClasses(9)=Class'NewNet_ONSAVRiLPickup'
     WeaponPickupClasses(10)=Class'NewNet_ONSMineLayerPickup'
     WeaponPickupClasses(11)=Class'NewNet_ONSGrenadePickup'
     WeaponPickupClasses(12)=Class'NewNet_SuperShockRiflePickup'
     WeaponPickupClassNames(0)="WSUTComp.NewNet_ShockRiflePickup"
     WeaponPickupClassNames(1)="WSUTComp.NewNet_LinkGunPickup"
     WeaponPickupClassNames(2)="WSUTComp.NewNet_MiniGunPickup"
     WeaponPickupClassNames(3)="WSUTComp.NewNet_FlakCannonPickup"
     WeaponPickupClassNames(4)="WSUTComp.NewNet_RocketLauncherPickup"
     WeaponPickupClassNames(5)="WSUTComp.NewNet_SniperRiflePickup"
     WeaponPickupClassNames(6)="WSUTComp.NewNet_BioRiflePickup"
     WeaponPickupClassNames(7)="WSUTComp.NewNet_AssaultRiflePickup"
     WeaponPickupClassNames(8)="WSUTComp.NewNet_ClassicSniperRiflePickup"
     WeaponPickupClassNames(9)="WSUTComp.NewNet_ONSAVRiLPickup"
     WeaponPickupClassNames(10)="WSUTComp.NewNet_ONSMineLayerPickup"
     WeaponPickupClassNames(11)="WSUTComp.NewNet_ONSGrenadePickup"
     WeaponPickupClassNames(12)="WSUTComp.NewNet_SuperShockRiflePickup"

    // replaced UTComp classes
     WeaponClassesUTComp(0)=Class'UTComp_ShockRifle'
     WeaponClassesUTComp(1)=Class'UTComp_LinkGun'
     WeaponClassesUTComp(2)=Class'UTComp_MiniGun'
     WeaponClassesUTComp(3)=Class'UTComp_FlakCannon'
     WeaponClassesUTComp(4)=Class'UTComp_RocketLauncher'
     WeaponClassesUTComp(5)=Class'UTComp_SniperRifle'
     WeaponClassesUTComp(6)=Class'UTComp_BioRifle'
     WeaponClassesUTComp(7)=Class'UTComp_AssaultRifle'
     WeaponClassesUTComp(8)=Class'UTComp_ClassicSniperRifle'
     WeaponClassesUTComp(9)=Class'UTComp_ONSAVRiL'
     WeaponClassesUTComp(10)=Class'UTComp_ONSMineLayer'
     WeaponClassesUTComp(11)=Class'UTComp_ONSGrenadeLauncher'
     WeaponClassesUTComp(12)=Class'UTComp_SuperShockRifle'
     WeaponPickupClassesUTComp(0)=Class'UTComp_ShockRiflePickup'
     WeaponPickupClassesUTComp(1)=Class'UTComp_LinkGunPickup'
     WeaponPickupClassesUTComp(2)=Class'UTComp_MiniGunPickup'
     WeaponPickupClassesUTComp(3)=Class'UTComp_FlakCannonPickup'
     WeaponPickupClassesUTComp(4)=Class'UTComp_RocketLauncherPickup'
     WeaponPickupClassesUTComp(5)=Class'UTComp_SniperRiflePickup'
     WeaponPickupClassesUTComp(6)=Class'UTComp_BioRiflePickup'
     WeaponPickupClassesUTComp(7)=Class'UTComp_AssaultRiflePickup'
     WeaponPickupClassesUTComp(8)=Class'UTComp_ClassicSniperRiflePickup'
     WeaponPickupClassesUTComp(9)=Class'UTComp_ONSAVRiLPickup'
     WeaponPickupClassesUTComp(10)=Class'UTComp_ONSMineLayerPickup'
     WeaponPickupClassesUTComp(11)=Class'UTComp_ONSGrenadePickup'
     WeaponPickupClassesUTComp(12)=Class'UTComp_SuperShockRiflePickup'
     WeaponPickupClassNamesUTComp(0)="WSUTComp.UTComp_ShockRiflePickup"
     WeaponPickupClassNamesUTComp(1)="WSUTComp.UTComp_LinkGunPickup"
     WeaponPickupClassNamesUTComp(2)="WSUTComp.UTComp_MiniGunPickup"
     WeaponPickupClassNamesUTComp(3)="WSUTComp.UTComp_FlakCannonPickup"
     WeaponPickupClassNamesUTComp(4)="WSUTComp.UTComp_RocketLauncherPickup"
     WeaponPickupClassNamesUTComp(5)="WSUTComp.UTComp_SniperRiflePickup"
     WeaponPickupClassNamesUTComp(6)="WSUTComp.UTComp_BioRiflePickup"
     WeaponPickupClassNamesUTComp(7)="WSUTComp.UTComp_AssaultRiflePickup"
     WeaponPickupClassNamesUTComp(8)="WSUTComp.UTComp_ClassicSniperRiflePickup"
     WeaponPickupClassNamesUTComp(9)="WSUTComp.UTComp_ONSAVRiLPickup"
     WeaponPickupClassNamesUTComp(10)="WSUTComp.UTComp_ONSMineLayerPickup"
     WeaponPickupClassNamesUTComp(11)="WSUTComp.UTComp_ONSGrenadePickup"
     WeaponPickupClassNamesUTComp(12)="WSUTComp.UTComp_SuperShockRiflePickup"

     bShieldFix=true

     bAllowRestartVoteEvenIfMapVotingIsTurnedOff=false

     CapBonus = 5
     FlagKillBonus = 3
     CoverBonus = 4
     SealBonus = 4
     GrabBonus = 0
     MinimalCapBonus = 5
     BaseReturnBonus = 0.500000
     MidReturnBonus = 2.000000
     EnemyBaseReturnBonus = 5.000000
     CloseSaveReturnBonus = 10.000000


     CoverMsgType = 3
     CoverSpreeMsgType = 3
     SealMsgType = 3
     SavedMsgType = 3

     bShowSealRewardConsoleMsg = true
     bShowAssistConsoleMsg = true

     bSilentAdmin=true
     bEnableWhitelist=false
     bUseWhitelist=false
     WhitelistBanMessage="Not allowed.  Contact the server administrator to gain access"
     bUseDefaultScoreboardColor=false

     SuicideInterval = 3

     IgnoredHitSounds(0)="FireKill"

     bAllowColorWeapons=true
     bDamageIndicator=true

     bEnableEmoticons=true
     bFastWeaponSwitch=true
     bChargedWeaponsNoSpawnProtection=false

     bKeepMomentumOnLanding=true
     MaxSavedMoves=750
     // MOVE-TRIM
     bTrimSavedMoves=true
     // MOVE-MERGE
     bMergeMoves=true
     NetMoveDelta=0.011
     MaxResponseTime=0.125000
     bMoveErrorAccumFix=false
     MoveErrorAccumFixValue=0.009
     SlopeClearance=0.1

     bLimitTaunts=false
     TauntCount=10

     bAllowTeamRadar=false
     TeamRadarCullDistance=10000.0
     bAllowTeamRadarMap=false
	 
	 bDisableCameraShake=false
	 bAllowTerrainDodge=false

     bUseUTCompStats=true

     StartingHealth=100
     StartingArmor=0
	 bUseLinkMesh=true
}

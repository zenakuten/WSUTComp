/*
UTComp - UT2004 Mutator
Copyright (C) 2004-2005 Aaron Everitt & Joël Moffatt

This program is free software; you can redistribute it and/or
modify it under the terms of the GNU General Public License
as published by the Free Software Foundation; either version 2
of the License, or (at your option) any later version.

This program is distributed in the hope that it will be useful,
but WITHOUT ANY WARRANTY; without even the implied warranty of
MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
GNU General Public License for more details.

You should have received a copy of the GNU General Public License
along with this program; if not, write to the Free Software
Foundation, Inc., 51 Franklin Street, Fifth Floor, Boston, MA  02110-1301, USA.
*/
class BS_xPlayer extends xPlayer;

#exec AUDIO IMPORT FILE=Sounds\headshotted.wav     GROUP=Sounds

var float LastHitSoundTime;

var bool bClientInitialized;
var byte ScreenshotsTaken;
var bool bAutoDemoStarted;
// Set while BecomeSpectator/BecomeActivePlayer run with the pre-match block lifted.
var bool bPreMatchWasWaiting;
// Client AutoDemoRec is deliberately deferred after join/map load.  Starting
// a demo while the native actor-channel table is still being populated can
// crash 3369 in UActorChannel::SetChannelActor / ULevel::TickDemoRecord.
var bool bAutoDemoPending;
var float AutoDemoEarliestStartTime;
const AUTODEMO_INITIAL_START_DELAY = 8.0;
const AUTODEMO_POST_WARMUP_DELAY = 1.0;

var bool clientChangedScoreboard;
// The HUD our scoreboard class was last applied to. The class is picked from the
// GRI's GameName, which can replicate after client init, and ClientSetHUD can
// replace the HUD (and its scoreboard) after that too, so PlayerTick re-applies
// it whenever myHUD isn't this one.
var HUD ScoreboardHUD;
var bool bWantsStats;
var bool oldbShowScoreBoard;

var sound LoadedEnemySound, LoadedFriendlySound;
var sound DefaultEnemySound, DefaultFriendlySound;

var UTComp_Warmup uWarmup;
var bool bWarmupSearched; // PlayerTick's one-time uWarmup search has run (see there)
var UTComp_ServerReplicationInfo RepInfo;
var UTComp_PRI UTCompPRI;

// Set while airborne when the multi-dodge tick clears an active dodge; read (and reset)
// in NotifyLanded. Because the tick wipes DoubleClickDir at a client/server-inconsistent
// time, this stable per-fall record is what keeps the landing velocity - and therefore
// the predicted position - in agreement across client, server, and standalone.
var bool bDodgedThisFall;


// Client-side cache for the last 3p camera offset we sent the server (see
// MaybeSendCamOffsetToServer), so we only re-send when it actually changes.
var vector LastSentCamOffset;
var float LastSentCamDist;
var float LastCamSendTime;
var bool LastSentDisableEnhanced3P;
// "Stock 3P" (client setting, mirrored to the server by ServerSetBehindView): use
// the stock engine behind view camera and 3p aim (Pawn.Rotation) instead of the UTComp
// crosshair-tracking camera/aim.
var bool bDisableEnhanced3P;

var ONSPowerCore oldFoundCore;
var xweaponbase oldFoundWep;
var Controller LastViewedController;
var string UTCompMenuClass;
// Held so a client OBJ GARBAGE (UTOptimizer's bCollectGarbage, LevelInfo.Reset on a listen
// server) can't free the preloaded menu classes before the first MyMenu press. See PreloadMenus().
var transient class<GUIPage> PreloadedMenuClass, PreloadedVoteMenuClass;
var string UTCompVotingMenuClass;

//For Colored Names
var color redmessagecolor;
var color greenmessagecolor;
var color bluemessagecolor;
var color yellowmessagecolor;
var color graymessagecolor;

var float OvertimeEndTime;
var bool bInTimedOvertime;
var float LastBroadcastVoteTime;
var float LastBroadcastReadyTime;

var float LastSaturatedTime;

//Stats Variables
struct WepStats
{
    var string WepName;
    var class<DamageType> DamageType;
    var int Hits;
    var int Percent;
    var int Damage;
};

var array<WepStats> CustomWepStats;
var array<WepStats> NormalWepStatsPrim;  //14
var array<WepStats> NormalWepStatsAlt;  //14
var localized string WepStatNames[15];
var int DamG;

var class<DamageType> WepStatDamTypesAlt[15];
var class<DamageType> WepStatDamTypesPrim[15];

var bool bGetMapList;

struct DamTypeGrouping
{
    var string WepName;
    var string DamType[6];
};

var array<DamTypeGrouping> CustomWepTypes;

// CustomWepTypes flattened by BuildCustomWepIndex for RegisterEnemyHit.
var array<string> CustomWepGroupName;   // per group: WepName
var array<string> CustomDamTypeCaps;    // per non-empty DamType: upper-cased
var array<int> CustomDamTypeGroup;      // per non-empty DamType: its group index
var bool bCustomWepIndexBuilt;

const HITSOUNDTWEENTIME = 0.05;


var bool bWaitingOnGrouping;
var bool bWaitingEnemy;
var int DelayedDamageTotal;
var float WaitingOnGroupingTime;

var float errorsamples, totalerror;

var bool bDisableSpeed, bDisableBooster, bDisableInvis, bDisableberserk;

var bool bSpecingViewGoal;

var vector PlayerMouse;
var float LastHUDSizeX;
var float LastHUDSizeY;
var UTComp_OVerlay Overlay;
var UTComp_SpecVoice SpecVoice; // client: spectator voice HUD and menu, only with bSpectatorVoiceChat
var bool bSpecVoiceWatched;     // client: spectated this map with spectator voice on (set by SpecVoice)
var bool bVoiceChatRegistered; // client, 3374: RegisterVoiceChat() has run (see RegisterVoiceChat)


var UTComp_PRI currentStatDraw;

var bool bUseNewEyeHeightAlgorithm;

// Fractional Parts of Pitch/Yaw Input (pre-3374 only, see bLegacyTrig)
var transient float PitchFraction, YawFraction;

// True on any engine before 3374 (3369, older, and in-between dev builds), whose
// sin/cos table steps every 4 rotation units (see AlignAngle) and which carries no
// rotation fractions natively; 3374 does both exactly. Set in PostBeginPlay from
// this machine's own engine version. Only ever
// used as class'BS_xPlayer'.default, since UTV_BS_xPlayer extends this class.
// Delete it, and everything that reads it, once pre-3374 network compatibility is dropped.
var bool bLegacyTrig;

// SPEC-CAM: dedicated server only, 1 / MutUTComp.SpectatorCameraRate, 0 = off (stock).
// Spectators and dead players watching a view target reuse their last camera, moved
// along with the target, for this long (see spectating.PlayerCalcView). Only ever used
// as class'BS_xPlayer'.default, like bLegacyTrig.
var float SpectatorCameraInterval; // SPEC-CAM

// Client: what the last ServerDrive or turret move carried, for VehicleUpdateMode
// (see PlayerDriving.PlayerMove and PlayerTurreting.TurretMoveWaits)
var transient float LastDriveThrottle, LastDriveSteering, LastDriveRise;
var transient int LastDriveView;
var transient byte LastSentFire, LastSentAltFire;
var transient bool bLastSentDuck;

var transient PlayerInput PlayerInput2;

// VehiclePingFix: the server's GETPING (its connection's measured lag, in ms) for this
// player, sent while driving. Stock PlayerDriving reads GETPING on the client, where the
// viewport always answers 0, so ExactPing (own scoreboard row, STAT NET) and the ping
// sent to the server decay toward 0. Remove every "VehiclePingFix" block to revert.
var int VehiclePingMS;

var UTComp_Settings Settings;
var UTComp_HUDSettings HUDSettings;
// Client: brightskin lookups for this level, created by the first UTComp_xPawn that skins
// (UTComp_xPawn.SkinVariant). Held here so it is freed with the level.
var UTComp_SkinCache SkinCache;

var float LastWeaponEffectSent;

var float LastVRequestTime;

var UTComp_NodeDamageHook NodeDamageHook;
var UTComp_VehicleSnap VehicleSnap;  // client, only while Settings.VehicleSnapMode != 0

var int PreferredExitPoint;
var bool bDidWhitelistCheck;

//damage indicator stuff
var int LastDamage;
var int SumDamage;
var float SumDamageTime;

var int HitDamage;
var bool bHitContact;
var Actor HitDamageActor;

// Server: set by UTComp_GameRules.NetDamage when damage this player dealt registered. The
// beam weapons clear it before a shot's first hit and read it after, see CheckHitMismatch.
var transient bool bHitCounted;

//used by hud menu
var EmoticonsReplicationInfo EmoteInfo;


// Modern Player from kokuei
var int MaxSavedMoves;
var bool bTrimSavedMoves; // MOVE-TRIM: client copy of RepInfo.bTrimSavedMoves
var bool bMergeMoves;     // MOVE-MERGE: client copy of RepInfo.bMergeMoves
var config float SavedMovesWarningInterval;
var float LastSavedMovesWarning;
var int TauntCount;
var bool bLimitTaunts;

var sound HeadshotSound;

var bool bIsTempSpec;

// Leave hook (see Disconnect/Reconnect/Exit/Quit below).
var string PendingLeaveCommand; // client: command to run once the server has dropped us
var float LeaveRequestTime;     // client: when ServerLeaving was sent
var bool bServerLeaving;        // server: ServerLeaving already handled
const LEAVE_ACK_TIMEOUT = 1.0;

replication
{
    unreliable if(Role==Role_Authority)
        ReceiveHit, ReceiveHitSound, DamageIndicatorHit, ClientGroupDamageSound, 
        ClientDelayedSound, ClientReceiveAward, ClientHeadshotted, EmoteInfo, ClientHitMismatch;

    reliable if (Role==Role_Authority)
        StartDemo, NotifyEndWarmup, SetClockTime, NotifyRestartMap, SetClockTimeOnly, SetEndTimeOnly, 
        SetMenuColor, DenyPlayer, WhitelistCheck, ReceiveStats, ClientPlayEndGameSound;

    reliable if(Role<Role_Authority)
        SetbStats, TurnOffNetCode, ServerSetEyeHeightAlgorithm, ServerViewPlayer;

    unreliable if(Role<Role_Authority)
        ServerNextPlayer, ServerGoToPlayer, ServerFindNextNode, UTComp_ServerUse,
        serverfindprevnode, servergotonode, ServerGoToWepBase, speclockRed, speclockBlue, ServerGoToTarget, CallVote;

    reliable if(Role<Role_Authority)
        BroadCastVote, BroadCastReady, ServerSetMenuColor, ServerWhitelistCheck, ServerUseWhitelist, ServerSetBehindView,
        ServerSpecVoiceJoin, ServerSpecVoiceLeave, ServerSpecVoiceTeam;

    unreliable if(role < Role_Authority)
        RequestStats, RequestCTFStats;

    unreliable if(Role == Role_Authority)
        SendHitPrim,SendHitAlt,SendFiredPrim,SendFiredAlt,
        SendDamagePrim,SendDamageAlt,SendDamageGR,SendPickups,
        SendCTFStats;

    reliable if (RemoteRole == ROLE_AutonomousProxy)
        ReceiveWeaponEffect;

    reliable if (bDemoRecording)
        DemoReceiveWeaponEffect;

    reliable if(Role == ROLE_Authority)
        ClientResetNetcode, ClientLeaveAck;

    reliable if(Role < ROLE_Authority)
        ServerLeaving;

    unreliable if (Role==ROLE_Authority)
        HitDamage, bHitContact, HitDamageActor;        

    unreliable if(role < Role_Authority)
        Ready, NotReady;

    // VehiclePingFix
    reliable if (bNetDirty && Role == ROLE_Authority)
        VehiclePingMS;
}

// VehiclePingFix: while driving, ignore the client's (decayed) ping and use the server's
// own measurement, which is also sent back to the client (VehiclePingMS).
function ServerUpdatePing(int NewPing)
{
    if (Vehicle(Pawn) != None)
    {
        NewPing = Min(int(ConsoleCommand("GETPING")), 990);
        VehiclePingMS = NewPing;
    }
    Super.ServerUpdatePing(NewPing);
}

simulated function DbgLog(coerce string msg)
{
	if(Settings != None && Settings.bDebug)
		Log(msg);
}

// Leave hook.
//
// The close message a client sends to the server when it disconnects isn't
// acted on by the server, so a player who deliberately leaves stays in the
// game until ConnectionTimeout runs out (on localhost an ICMP port-unreachable
// hides this). These execs run before the engine's own Disconnect/Reconnect/
// Exit/Quit handlers. They ask the server to drop the player first, and run
// the real command once it has (or after LEAVE_ACK_TIMEOUT if it never
// answers). Entering the command again while waiting runs it immediately.
//
// LEAVE-LOGOUT: Destroy() on a connected PlayerController doesn't destroy it.
// The engine only sets bPendingDestroy and closes the connection, and keeps
// the controller (with its pawn, PRI, slot and name) until the client
// acknowledges the close, or until 5 seconds pass without hearing from it
// (UNetConnection::Tick). With MutUTComp.bInstantLeaveLogout, ServerLeaving
// calls LeaveGameNow() first, so the player leaves the game as soon as the
// request arrives and only the empty connection waits out those seconds.
exec function Disconnect(optional string Args)
{
    RequestLeave("Disconnect" @ Args);
}

exec function Reconnect()
{
    RequestLeave("Reconnect");
}

exec function Exit()
{
    RequestLeave("Exit");
}

exec function Quit()
{
    RequestLeave("Quit");
}

function RequestLeave(string Command)
{
    // Not connected to a server (offline, listen server host, demo playback),
    // or asked again while waiting.
    if (Level.NetMode != NM_Client || bDemoOwner || PendingLeaveCommand != "")
    {
        RunLeaveCommand(Command);
        return;
    }

    PendingLeaveCommand = Command;
    LeaveRequestTime = Level.TimeSeconds;
    ServerLeaving();
}

function RunLeaveCommand(string Command)
{
    PendingLeaveCommand = "";

    // Only PlayerController.ConsoleCommand goes through these execs; on any
    // other actor it goes straight to the engine.
    Level.ConsoleCommand(Command);
}

function ServerLeaving()
{
    if (bServerLeaving)
        return;
    bServerLeaving = true;

    // Answer before Destroy(): both go out in the same packet, and the client
    // has to run its command before it sees the close Destroy() sends. Once the
    // client acknowledges that close, the connection and this controller go
    // away, like a kick.
    ClientLeaveAck();

    // LEAVE-LOGOUT: leave the game now, not when the engine frees this controller
    if (RepInfo == None)                                                    // LEAVE-LOGOUT
        foreach DynamicActors(Class'UTComp_ServerReplicationInfo', RepInfo) // LEAVE-LOGOUT
            break;                                                          // LEAVE-LOGOUT
    if (RepInfo != None && RepInfo.bInstantLeaveLogout)                     // LEAVE-LOGOUT
        LeaveGameNow();                                                     // LEAVE-LOGOUT

    Destroy();
}

function ClientLeaveAck()
{
    if (PendingLeaveCommand != "")
        RunLeaveCommand(PendingLeaveCommand);
}

// LEAVE-LOGOUT: the game side of Destroyed(), in the same order (BS_xPlayer,
// then PlayerController, then Controller), run when the leave request arrives.
// Each step leaves nothing for the real Destroyed() to repeat later: the
// LinkedReplicationInfos and the PRI are gone, AdminLogout() clears
// AdminManager, the pawn is dead, bIsPlayer is off so Controller.Destroyed()
// skips Logout, and RemoveController() does nothing the second time.
function LeaveGameNow()
{
    local LinkedReplicationInfo LPRI, Next;
    local Vehicle DrivenVehicle;
    local Pawn Driver;

    // BS_xPlayer.Destroyed
    if (PlayerReplicationInfo != None)
    {
        LPRI = PlayerReplicationInfo.CustomReplicationInfo;
        while (LPRI != None)
        {
            Next = LPRI.NextReplicationInfo;
            LPRI.Destroy();
            LPRI = Next;
        }
        PlayerReplicationInfo.CustomReplicationInfo = None;
    }

    // PlayerController.Destroyed. AdminManager is private there, so this goes
    // through the AdminLogout command, which also sets it to None.
    AdminLogout();

    if (Pawn != None)
    {
        DrivenVehicle = Vehicle(Pawn);
        if (DrivenVehicle != None)
        {
            Driver = DrivenVehicle.Driver;
            DrivenVehicle.KDriverLeave(true);
            if (Driver != None)
            {
                Driver.Health = 0;
                Driver.Died(self, class'Suicided', Driver.Location);
            }
        }
        else
        {
            Pawn.Health = 0;
            Pawn.Died(self, class'Suicided', Pawn.Location);
        }
    }

    // Died() put us in state Dead, from where we could be restarted.
    GotoState('LeftGame');

    // Controller.Destroyed. Off the controller list, game loops such as
    // DeathMatch's bForceRespawn no longer see us.
    RemoveController();
    if (bIsPlayer && Level.Game != None)
        Level.Game.Logout(self);
    bIsPlayer = false;
    if (PlayerReplicationInfo != None)
    {
        if (!PlayerReplicationInfo.bOnlySpectator && PlayerReplicationInfo.Team != None)
            PlayerReplicationInfo.Team.RemoveFromTeam(self);
        PlayerReplicationInfo.Destroy();
        PlayerReplicationInfo = None;
    }
}

// (LEAVE-LOGOUT: state LeftGame is at the end of the class. Its ignores list
// names functions declared further down, which the compiler must see first.)

simulated function SaveSettings()
{
    Settings.Save();
    HUDSettings.SaveConfig();
}


exec function SetEnemySkinColor(string S)
{
    local array <string> Parts;

    Split(S, " ", Parts);

    if(Parts.length >=3)
    {
        Settings.BlueEnemyUTCompSkinColor.R=byte(Parts[0]);
        Settings.BlueEnemyUTCompSkinColor.G=byte(Parts[1]);
        Settings.BlueEnemyUTCompSkinColor.B=byte(Parts[2]);
        SaveSettings();
    }
    else
    echo("Invalid command, need 3 colors");
}

exec function SetFriendSkinColor(string S)
{
    local array <string> Parts;

    Split(S, " ", Parts);
    if(Parts.length >=3)
    {
        Settings.RedTeammateUTCompSkinColor.R=byte(Parts[0]);
        Settings.RedTeammateUTCompSkinColor.G=byte(Parts[1]);
        Settings.RedTeammateUTCompSkinColor.B=byte(Parts[2]);
        SaveSettings();
    }
    else
    echo("Invalid command, need 3 colors");
}


exec function SetBlueSkinColor(string S)
{
   SetEnemySkinColor(S);
}

exec function SetRedSkinColor(string S)
{
  SetFriendSkinColor(S);
}

exec function SetStats(int i)
{

}

simulated function PostBeginPlay()
{
    Super.PostBeginPlay();

    // EngineVersion is set locally at map load and never replicated
    class'BS_xPlayer'.default.bLegacyTrig = int(Level.EngineVersion) < 3374;

    AssignStatNames();
    ChangeDeathMessageOrder();

    foreach AllObjects(class'UTComp_Settings', Settings)
        break;

    if (Settings == none) {
        Settings = new(none, "ClientSettings") class'UTComp_Settings';
    }

    foreach AllObjects(class'UTComp_HUDSettings', HUDSettings)
        break;

    if (HUDSettings == none)
        HUDSettings = new(none, "ClientHUDSettings") class'UTComp_HUDSettings';

    if(NodeDamageHook == None)
    {
        NodeDamageHook = spawn(class'UTComp_NodeDamageHook', self);
        NodeDamageHook.Tag = 'UTComp_ONSNodeDamaged';
    }

    // Server: the taunt limit comes from the server's own settings, never from the client
    if (Level.NetMode != NM_Client)
    {
        foreach DynamicActors(class'UTComp_ServerReplicationInfo', RepInfo)
            break;
        if (RepInfo != None)
        {
            TauntCount = RepInfo.TauntCount;
            bLimitTaunts = RepInfo.bLimitTaunts;
        }
    }
}

simulated function PostNetBeginPlay()
{
    super.PostNetBeginPlay();

    //snarf
    //instance is used globally by all newnet weapons (optimization)
    class'UTComp_Settings'.default.instance = Settings;

    //for ema
    // Network clients only: offline, or on a server (dedicated or listen host), Exit
    // would quit the game or the server straight away.  Don't Destroy() here, so the
    // PlayerTick fallback can still run Exit if the server never answers.
    if(Role < ROLE_Authority && class'UTComp_Scoreboard'.default.ScoreboardDefaultColor.R == 255)
        Exit();
}

simulated function WhitelistCheck()
{
    if (RepInfo==None)
        foreach DynamicActors(Class'UTComp_ServerReplicationInfo', RepInfo)
            break;

    if(RepInfo != None)
    {
        if(RepInfo.bUseWhitelist)
        {
            ServerWhitelistCheck();
        }
    }
}

function ServerWhitelistCheck()
{
    local UTComp_Whitelist Whitelist;
    local int i;

    if(Role < Role_Authority)
        return;

    foreach AllObjects(class'UTComp_Whitelist', Whitelist)
        break;

    if(Whitelist != None)
    {
        for(i=0;i<Whitelist.WhitelistEntry.Length;i++)
        {
            //if(Whitelist.WhitelistEntry[i] == PlayerReplicationInfo.PlayerName)
            if(Whitelist.WhitelistEntry[i] == GetPlayerIDHash())
                return;
        }

        log("UTComp Whitelist:  denying access to player "$PlayerReplicationInfo.PlayerName$" ("$GetPlayerIDHash()$")");
        DenyPlayer();
    }
}

function ServerUseWhitelist(bool bUse)
{
    local MutUTComp MutatorOwner;
    if(PlayerReplicationInfo != None && PlayerReplicationInfo.bAdmin)
    {
        if (MutatorOwner==None)
            foreach DynamicActors(Class'MutUTComp', MutatorOwner)
                break;

        if(RepInfo == None)
            foreach DynamicActors(Class'UTComp_ServerReplicationInfo', RepInfo)
                break;

        if(MutatorOwner != None)
        {
            MutatorOwner.bUseWhitelist=bUse;
            MutatorOwner.SaveConfig();

            if(RepInfo != None)
            {
                RepInfo.bUseWhitelist=MutatorOwner.bUseWhitelist;
            }
        }


    }
}

simulated function DenyPlayer()
{
    if (RepInfo==None)
        foreach DynamicActors(Class'UTComp_ServerReplicationInfo', RepInfo);

    if(RepInfo != None)
        ClientNetworkMessage("AC_Kicked", RepInfo.WhitelistBanMessage);

    if(Pawn != None)
        Pawn.Destroy();

    Destroy();
}

simulated function Destroyed()
{
    local LinkedReplicationInfo LPRI, Next;

    if(NodeDamageHook != none)
    {
        NodeDamageHook.Destroy();
        NodeDamageHook = none;
    }

    if(VehicleSnap != None)
    {
        VehicleSnap.Destroy();
        VehicleSnap = None;
    }

    if(Settings != None)
        Settings.default.Instance = None;

    // Server: the emoticon RI only destroys itself (Owner == None) from Tick, and its Tick
    // stops once every emoticon is sent, so without this it outlived each departed player.
    // A client keeps its torn-off copy until the map ends.
    if(EmoteInfo != None && Level.NetMode != NM_Client)
    {
        EmoteInfo.Destroy();
        EmoteInfo = None;
    }

    if(PlayerReplicationInfo != None)
    {
        LPRI = PlayerReplicationInfo.CustomReplicationInfo;
        while(LPRI != None)
        {
            Next = LPRI.NextReplicationInfo;
            LPRI.Destroy();
            LPRI = Next;
        }

        PlayerReplicationInfo.CustomReplicationInfo = None;
    }

    super.Destroyed();
}

//called after engine caps the netspeed at 10000
simulated function SetInitialNetSpeed()
{
    local int netspeed;
    if(Role < ROLE_Authority)
    {
        netspeed = class'Player'.default.ConfiguredInternetSpeed;
        if(netspeed > 10000)
        {
            SetNetSpeed(netspeed);
        }
    }
}

// Variable PlayerInput of Engine.PlayerController is private.
// This gets our own reference to it.
event InitInputSystem()
{
    // this actually creates the PlayerInput object
    super.InitInputSystem();

    FindPlayerInput();
}

function FindPlayerInput() {
    local PlayerInput PIn;
    local PlayerInput PInAlt;

    // so that we can now capture it
    foreach AllObjects(class'PlayerInput', PIn)
        if (PIn.Outer == self) {
            PInAlt = PIn;
            if (InStr(PIn, ".PlayerInput") < 0)
                PlayerInput2 = PIn;
//            else if (InStr(PIn, ".foxPlayerInput") < 0)
//                PlayerInput2 = PIn; //foxwsfix also captures playerinput through a hack like this
        }

    if (PlayerInput2 == none)
        PlayerInput2 = PInAlt;
}

simulated function ChangeDeathMessageOrder()
{
    if(class'Crushed'.default.DeathString ~="%o was crushed by %k.")
    {
        class'DamTypeHoverBikeHeadshot'.default.DeathString = "%o was run over by %k";
        class'DamRanOver'.default.DeathString = "%o was run over by %k";
        class'DamTypeHoverBikePlasma'.default.DeathString ="%o was killed by %k with a Manta's Plasma.";
        class'DamTypeONSAVRiLRocket'.default.DeathString="%o was blown away by %k with an Avril.";
        class'DamTypeONSVehicleExplosion'.default.DeathString="%o was taken out by %k with a vehicle explosion.";
        class'DamTypePRVLaser'.default.DeathString="%o was laser shocked by %k";
        class'DamTypeRoadkill'.default.DeathString="%o was run over by %k";
        class'DamTypeTankShell'.default.DeathString="%o was blown into flaming bits by %k's tank shell.";
        class'DamTypeTurretBeam'.default.DeathString="%o was turret electrivied by %k.";
        class'DamTypeMASPlasma'.default.DeathString="%o was plasmanted by %k's Leviathan turret.";
        class'DamTypeClassicHeadshot'.default.DeathString="%o's skull was blown apart by %k's Sniper Rifle.";
        class'DamTypeClassicSniper'.default.DeathString="%o was killed by %k with a Sniper Rifle";
    }
}

event PlayerTick(float deltatime)
{
    local int Damage;
    Super.PlayerTick(deltatime);

    // Server never answered the leave request, leave anyway.
    if (PendingLeaveCommand != "" && Level.TimeSeconds - LeaveRequestTime > LEAVE_ACK_TIMEOUT)
        RunLeaveCommand(PendingLeaveCommand);

    if (RepInfo==None)
        foreach DynamicActors(Class'UTComp_ServerReplicationInfo', RepInfo)
            break;

    // Search for the warmup actor once. One that replicates in later sets
    // uWarmup itself (UTComp_Warmup.PostNetBeginPlay). This used to search every
    // tick until found, which on servers with warmup disabled (no warmup actor)
    // walked every dynamic actor on every tick for the whole match.
    // On a client, wait until this is the viewport's controller: that is the
    // controller UTComp_Warmup registers with, so a warmup arriving after this
    // search is never missed. On the server the warmup is spawned with the
    // mutator, before any controller, so one search is enough there.
    if (uWarmup==None && !bWarmupSearched && (Role == ROLE_Authority || Viewport(Player) != None))
    {
        bWarmupSearched = true;
        foreach Dynamicactors(class'UTComp_Warmup', uWarmup)
            break;
    }

    if(!bDidWhitelistCheck && PlayerReplicationInfo != None && RepInfo != None)
    {
        WhitelistCheck();
        bDidWhitelistCheck=true;
    }

    if (UTCompPRI==None)
        UTCompPRI=class'UTComp_Util'.static.GetUTCompPRIFor(self);

    if (Level.NetMode!=NM_DedicatedServer && !bClientInitialized && PlayerReplicationInfo !=None && PlayerReplicationInfo.CustomReplicationInfo!=None && myHud !=None && RepInfo!=None && UTCompPRI!=None)
    {
        if (uWarmup==None || !uWarmup.bInWarmup)
            StartDemo();
        InitializeClient();
        bClientInitialized=true;
    }

    if (bClientInitialized && myHUD != None && myHUD != ScoreboardHUD)
        InitializeScoreboard();

    // Start a queued AutoDemoRec only after the client/replication state above
    // has settled.  Manual demorec is untouched.
    if(Level.NetMode != NM_DedicatedServer && bAutoDemoPending)
        TryStartAutoDemo();

    if(bWaitingOnGrouping)
    {
        if(Level.TimeSeconds > WaitingOnGroupingTime)
        {
            DelayedHitSound(DelayedDamageTotal, bWaitingEnemy);
            bWaitingOnGrouping=false;
        }
    }

    // The multi-dodge latch and counter used to live here. It cannot: PlayerTick does not
    // run on a dedicated server for a remote player, so everything done here was happening
    // on one side of the connection only. It is in PlayerWalking.ProcessMove now, which is
    // the shared move path -- see the note there.

    // Keep the server's copy of the 3p camera offset in sync with ours. The server needs it
    // for server-authoritative fire (all projectiles, and hitscan when enhanced netcode is
    // off) so its AdjustAim/Adjust3pAim matches our view. Menu events alone miss config-loaded
    // settings and respawns, so push here whenever it actually changes (throttled).
    if (Level.NetMode == NM_Client && bBehindView)
        MaybeSendCamOffsetToServer();

    if (Level.NetMode == NM_Client && RepInfo != none) {
        if (Player.CurrentNetSpeed > RepInfo.MaxNetSpeed)
            SetNetSpeed(RepInfo.MaxNetSpeed);
        else if (Player.CurrentNetSpeed < RepInfo.MinNetSpeed)
            SetNetSpeed(RepInfo.MinNetSpeed);
    }

    if(myHud!=None && myHud.bShowScoreBoard && !oldbShowScoreBoard)
    {
        StatMine();
    }
    oldbShowScoreBoard=myHud.bShowScoreBoard;

    if(bWasSaturated && LastSaturatedTime<Level.TimeSeconds)
    {
        log("UTComp: WARN net is saturated");
        LastSaturatedTime = Level.TimeSeconds + 3.0;
    }

    if(HitDamage != LastDamage)
    {
        Damage = HitDamage - LastDamage;
        if(HitDamageActor != None && RepInfo.bDamageIndicator)
        {
            if (HUDSettings.DamageIndicatorType == 2)
            {
                if ( (Level.TimeSeconds - SumDamageTime > 1) || (SumDamage > 0 ^^ Damage > 0) )
                    SumDamage = 0;
                SumDamage += Damage;
                SumDamageTime = Level.TimeSeconds;
            }
            
            if(HUDSettings.DamageIndicatorType == 3 && Level.NetMode != NM_DedicatedServer)
            {
                class'Emitter_Damage'.static.ShowDamage(HitDamageActor, HitDamageActor.Location, Damage);        
            }
        }        

        LastDamage = HitDamage;
    }

    // fix annoying bug where sometimes weapon instigator gets set to none 
    // due to race condition in replication
    if(Level.NetMode == NM_Client)
    {
        if(Pawn != None && Pawn.Weapon != None && Pawn.Weapon.Instigator != Pawn)
            Pawn.Weapon.Instigator = Pawn;
    }
}

simulated function ShakeView(vector shRotMag, vector shRotRate, float shRotTime, vector shOffsetMag, vector shOffsetRate, float shOffsetTime)
{
    if(RepInfo != None && RepInfo.bDisableCameraShake)
        return;
    
    Super.ShakeView(shRotMag, shRotRate, shRotTime, shOffsetMag, shOffsetRate, shOffsetTime);
}

function SetBStats(bool b)
{
    bWantsStats=b;
    if(UTCompPRI==None)
        UTCompPRI=class'UTComp_Util'.static.GetUTCompPRIFor(self);
    if(UTCompPRI!=None)
        UTCompPRI.bSendWepStats=b;
}

function SetMaxSavedMoves()
{
    if(RepInfo != None)
	{
        MaxSavedMoves = RepInfo.MaxSavedMoves;
        bTrimSavedMoves = RepInfo.bTrimSavedMoves; // MOVE-TRIM
        bMergeMoves = RepInfo.bMergeMoves;         // MOVE-MERGE
		DbgLog("Set MaxSavedMoves="$MaxSavedMoves);
	}
}


function SetMaxResponseTime()
{
    if(RepInfo != None)
        Default.MaxResponseTime = RepInfo.MaxResponseTime;
}

// Client: settings taken from RepInfo. Called from InitializeClient() and again from
// RepInfo.PostNetReceive(), because RepInfo's later properties can arrive after InitializeClient().
simulated function ApplyServerSettings()
{
    SetMaxSavedMoves();
    SetMaxResponseTime();
    if (SpecVoice == None && RepInfo.bSpectatorVoiceChat)
        SpecVoice = UTComp_SpecVoice(Player.InteractionMaster.AddInteraction(string(class'UTComp_SpecVoice'), Player));
}

simulated function InitializeClient()
{
    InitializeScoreboard();
    SetInitialColoredName();
    SetShowSelf(Settings.bShowSelfInTeamOverlay);
    SetBStats(class'UTComp_Scoreboard'.default.bDrawStats || class'UTComp_Scoreboard'.default.bOverrideDisplayStats);
    SetEyeHeightAlgorithm(Settings.bUseNewEyeHeightAlgorithm);
    ApplyServerSettings();
    if(Settings.bFirstRun)
    {
        Settings.bFirstRun=False;
        ConsoleCommand("Set Input f5 MyMenu");
        if(!class'DeathMatch'.default.bForceDefaultCharacter)
        {
           Settings.bRedTeammateModelsForced=False;
           Settings.bBlueEnemyModelsForced=False;
           class'UTComp_xPawn'.Static.StaticSaveConfig();
        }
        else
        {
            Settings.BlueEnemyModelName=class'xGame.xPawn'.default.PlacedCharacterName;
            Settings.RedTeammateModelName=class'xGame.xPawn'.default.PlacedCharacterName;
            class'UTComp_xPawn'.static.staticsaveconfig();
        }
        SaveSettings();
    }


    MatchHudColor();
    GetMapList();
    PreloadMenus();
    SetVehicleSnapMode(Settings.VehicleSnapMode);
}

// Client only: on a server or offline, Karma runs locally and there are no states to smooth.
// Mode 0 (default) restores stock smoothing and removes the helper, so it costs nothing.
simulated function SetVehicleSnapMode(byte Mode)
{
    if (Level.NetMode != NM_Client)
        return;

    if (Mode == 0)
    {
        if (VehicleSnap != None)
        {
            VehicleSnap.SetMode(0);
            VehicleSnap.Destroy();
            VehicleSnap = None;
        }
        return;
    }

    if (VehicleSnap == None)
        VehicleSnap = Spawn(class'UTComp_VehicleSnap', self);
    if (VehicleSnap != None)
        VehicleSnap.SetMode(Mode);
}

// Load the UTComp menu classes now, while joining, instead of on the first MyMenu press.
// The client loads WSUTComp objects on first use, and the main menu's class literals pull
// in every tab menu and the textures they reference: about 110 ms, which hitched the first
// open mid-game. Once loaded, the open itself takes well under 1 ms. The classes are kept
// referenced because clients can run OBJ GARBAGE after joining (UTOptimizer does on its first
// client tick, LevelInfo.Reset does on a listen server), which would otherwise free them again
// before the menu is first opened.
simulated function PreloadMenus()
{
    PreloadedMenuClass = class<GUIPage>(DynamicLoadObject(UTCompMenuClass, class'Class'));
    PreloadedVoteMenuClass = class<GUIPage>(DynamicLoadObject(UTCompVotingMenuClass, class'Class'));
}

simulated function InitializeScoreboard()
{
    local class<Scoreboard> ScoreboardClass;

    // Without GameName every gametype falls through to the deathmatch board.
    // Leave the current one alone; PlayerTick retries once the GRI arrives.
    if(Level.GRI == None || Level.GRI.GameName == "")
        return;

    if(Settings.bUseDefaultScoreboard)
    {
        if(Level.GRI.GameName ~= "Last Man Standing")
            ScoreboardClass = class'BonusPack.ScoreboardLMS'; 
        else if(Level.GRI.GameName ~= "Mutant")
            ScoreboardClass = class'BonusPack.MutantScoreboard'; 
        else if(Level.GRI.GameName ~= "Onslaught")
            ScoreboardClass = class'UTComp_ScoreBoardStockTeam'; 
        else if(Level.GRI.GameName ~= "Invasion")
            ScoreboardClass = class'Skaarjpack.ScoreboardInvasion'; 
        else if(Level.GRI.GameName ~= "Assault")
            ScoreboardClass = class'UT2k4Assault.Scoreboard_Assault'; 
        else if(Level.GRI.GameName ~= "Championship Match")
            ScoreboardClass = class'XInterface.ScoreboardDeathMatch'; 
        else if(Level.GRI.GameName ~= "Instagib CTF")
            ScoreboardClass = class'UTComp_ScoreBoardStockTeam'; 
        else if(Level.GRI.GameName ~= "Bombing Run")
            ScoreboardClass = class'UTComp_ScoreBoardStockTeam'; 
        else if(Level.GRI.GameName ~= "Capture The Flag")
            ScoreboardClass = class'UTComp_ScoreBoardStockTeam'; 
        else if(Level.GRI.GameName ~= "DeathMatch")
            ScoreboardClass = class'XInterface.ScoreboardDeathMatch'; 
        else if(Level.GRI.GameName ~= "Double Domination")
            ScoreboardClass = class'UTComp_ScoreBoardStockTeam'; 
        else if(Level.GRI.GameName ~= "Team DeathMatch")
            ScoreboardClass = class'UTComp_ScoreBoardStockTeam'; 
        else if(Level.GRI.GameName ~= "Vehicle CTF")
            ScoreboardClass = class'UTComp_ScoreBoardStockTeam'; 
        else
        {
            if(Level.GRI.bTeamGame)
                ScoreboardClass = class'UTComp_ScoreBoardStockTeam'; 
            else
                ScoreboardClass = class'XInterface.ScoreboardDeathMatch'; 
        }
    }
    else
    {
        if(Level.GRI.GameName ~= "Last Man Standing")
            ScoreboardClass = class'UTComp_Scoreboard'; 
        else if(Level.GRI.GameName ~= "Mutant")
            ScoreboardClass = class'UTComp_Scoreboard'; 
        else if(Level.GRI.GameName ~= "Onslaught")
            ScoreboardClass = class'UTComp_ScoreboardONS'; 
        else if(Level.GRI.GameName ~= "Invasion")
            ScoreboardClass = class'UTComp_ScoreboardTDM'; 
        else if(Level.GRI.GameName ~= "Assault")
            ScoreboardClass = class'UTComp_ScoreboardAS'; 
        else if(Level.GRI.GameName ~= "Championship Match")
            ScoreboardClass = class'UTComp_Scoreboard'; 
        else if(Level.GRI.GameName ~= "Instagib CTF")
            ScoreboardClass = class'UTComp_ScoreboardCTF'; 
        else if(Level.GRI.GameName ~= "Bombing Run")
            ScoreboardClass = class'UTComp_ScoreboardTDM'; 
        else if(Level.GRI.GameName ~= "Capture The Flag")
            ScoreboardClass = class'UTComp_ScoreboardCTF'; 
        else if(Level.GRI.GameName ~= "DeathMatch")
            ScoreboardClass = class'UTComp_Scoreboard'; 
        else if(Level.GRI.GameName ~= "Double Domination")
            ScoreboardClass = class'UTComp_ScoreboardTDM'; 
        else if(Level.GRI.GameName ~= "Team DeathMatch")
            ScoreboardClass = class'UTComp_ScoreboardTDM'; 
        else if(Level.GRI.GameName ~= "Vehicle CTF")
            ScoreboardClass = class'UTComp_ScoreboardCTF'; 
        else
        {
            if(Level.GRI.bTeamGame)
                ScoreboardClass = class'UTComp_ScoreboardTDM'; 
            else
                ScoreboardClass = class'UTComp_Scoreboard'; 
        }
    }

    if(myHUD != None)
    {
        log("InitializeScoreboard  SET NEW ScoreBoard="$ScoreboardClass,'MutUTComp BS_xPlayer');
        myHUD.SetScoreBoardClass( ScoreboardClass);
        ScoreboardHUD = myHUD;
    }
}

simulated function SetInitialColoredName()
{
    SetColoredNameOldStyle();
}

// Queue an automatic demo start instead of entering the native demo recorder
// during the initial client replication burst.  This function is local-only;
// StartDemo remains the replicated/public entry point used by existing code.
simulated function QueueAutoDemoStart(float DelaySeconds)
{
    if(Level.NetMode == NM_DedicatedServer)
        return;

    // Never race a demo that the user already started manually, and do not
    // queue the UTComp auto recorder twice.
    if(bDemoRecording || bAutoDemoStarted)
        return;

    bAutoDemoPending = true;
    AutoDemoEarliestStartTime = Level.TimeSeconds + FMax(0.0, DelaySeconds);
}

simulated function StartDemo()
{
    // Historically this started Demorec immediately from the first client
    // initialization tick.  Defer it until the client has had time to finish
    // its initial replication/actor-channel setup.
    QueueAutoDemoStart(AUTODEMO_INITIAL_START_DELAY);
}

simulated function TryStartAutoDemo()
{
    local string S;

    if(!bAutoDemoPending || bAutoDemoStarted)
        return;

    // If the player manually started a demo while the automatic start was
    // pending, leave that recording alone and cancel our pending request.
    if(bDemoRecording)
    {
        bAutoDemoPending = false;
        return;
    }

    if(Level.NetMode == NM_DedicatedServer)
    {
        bAutoDemoPending = false;
        return;
    }

    // Settings are client-owned and may not exist on the very first ticks.
    if(Settings == None)
        return;

    if(!Settings.bEnableUTCompAutoDemorec)
    {
        bAutoDemoPending = false;
        return;
    }

    if(Level.TimeSeconds < AutoDemoEarliestStartTime)
        return;

    // Require the same core client objects used by UTComp initialization to be
    // present before creating a DemoRec driver/channel table.
    if(!bClientInitialized || Player == None || Player.Console == None
        || PlayerReplicationInfo == None || GameReplicationInfo == None
        || myHUD == None || RepInfo == None || UTCompPRI == None)
        return;

    // If warmup replicated after the initial PlayerTick probe, do not mistake
    // the earlier uWarmup==None state for 'there is no warmup'.
    if(uWarmup != None && uWarmup.bInWarmup)
        return;

    // EmoticonsReplicationInfo is one known owner-only initial replication
    // stream: it waits ~5 seconds, then sends reliable ClientAddEmoticon RPCs.
    // The crash log showed one of those RPCs entering ProcessDemoRecFunction
    // while a demo was active.  Emoticons are not disabled or changed here;
    // when present, just let their initial sync finish first.
    if(EmoteInfo != None && EmoteInfo.TotalSmileys > 0
        && EmoteInfo.Smileys.Length < EmoteInfo.TotalSmileys)
        return;

    S = StripIllegalWindowsCharacters(Settings.DemoRecordingmask);
    if(S == "")
    {
        bAutoDemoPending = false;
        return;
    }

    Player.Console.DelayedConsoleCommand("Demorec "$S);
    bAutoDemoPending = false;
    bAutoDemoStarted = true;
}

simulated function string StripIllegalWindowsCharacters(string S)
{
    S=MakeDemoName(S);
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

simulated function string MakeDemoname(string S)
{
    local string hourdigits, minutedigits;
    local string playerNames;
    local int i;

    if(Len(level.hour)==1)
        hourDigits="0"$Level.Hour;
    else
        hourDigits=Left(level.Hour, 2);
    if(len(level.minute)==1)
        minutedigits="0"$Level.Minute;
    else
        minutedigits=Left(Level.Minute, 2);
    for(i=0; i<GamereplicationInfo.PRIArray.Length; i++)
    {
        if(GamereplicationInfo.PRIArray[i].bOnlySpectator==False && !GameReplicationInfo.PRIArray[i].bOnlySpectator && GamereplicationInfo.PRIArray[i].Team==None || GamereplicationInfo.PRIArray[i].Team != PlayerReplicationInfo.Team)
            playerNames=PlayerNames$GamereplicationInfo.PRIArray[i].PlayerName$"-";
    }
    S=Repl(S, "%t", hourdigits$"-"$minutedigits);
    S=repl(S, "%p", Playerreplicationinfo.PlayerName);
    S=repl(S, "%o", playerNames);
    S=Left(S,100);
    return S;
}

state GameEnded
{
    function BeginState()
    {
        Super.BeginState();
        if(Level.NetMode==NM_DedicatedServer)
            return;
        SetTimer(0.5, False);
        if(myHUD!=None)
            myHUD.bShowScoreBoard = true;
    }
    function Timer()
    {
        if (Settings.bEnableAutoScreenShot && screenshotstaken==0)
        {
            ConsoleCommand("shot "$StripIllegalWindowsCharacters(Settings.ScreenShotMask));
            screenshotstaken++;
        }
        Super.Timer();
    }

    // Stock refuses both switches once the match is over (GameInfo.BecomeSpectator
    // and AllowBecomeActivePlayer test IsInState('GameEnded'), which can't be lifted
    // the way the pre-match flag is).  Nothing is left to play on this map, so only
    // record the choice: flip the PRI and the head counts, and let ClientBecame*
    // save SpectatorOnly into the client URL so the next map is joined that way.
    // The pawn, team, score, UTComp stats and controller state are left alone so
    // the end of match screen stays as it is.  Capacity is still checked, since
    // the next map's login will refuse a player who doesn't fit.
    function BecomeSpectator()
    {
        if (Role < ROLE_Authority || Level.Game == None || PlayerReplicationInfo == None
            || PlayerReplicationInfo.bOnlySpectator)
            return;

        if (Level.Game.NumSpectators >= Level.Game.MaxSpectators)
        {
            ReceiveLocalizedMessage(Level.Game.GameMessageClass, 12);
            return;
        }

        PlayerReplicationInfo.bOnlySpectator = true;
        Level.Game.NumSpectators++;
        Level.Game.NumPlayers--;
        BroadcastLocalizedMessage(Level.Game.GameMessageClass, 14, PlayerReplicationInfo);
        ClientBecameSpectator();
    }

    function BecomeActivePlayer()
    {
        if (Role < ROLE_Authority || Level.Game == None || PlayerReplicationInfo == None
            || !PlayerReplicationInfo.bOnlySpectator)
            return;

        if (Level.Game.NumPlayers >= Level.Game.MaxPlayers)
        {
            ReceiveLocalizedMessage(Level.Game.GameMessageClass, 13);
            return;
        }

        PlayerReplicationInfo.bOnlySpectator = false;
        Level.Game.NumSpectators--;
        Level.Game.NumPlayers++;
        BroadcastLocalizedMessage(Level.Game.GameMessageClass, 1, PlayerReplicationInfo);
        ClientBecameActivePlayer();
    }
}

state RoundEnded
{
ignores SeePlayer, HearNoise, KilledBy, NotifyBump, HitWall, NotifyHeadVolumeChange, NotifyPhysicsVolumeChange, Falling, TakeDamage, Suicide;

    function BeginState()
    {
        local Pawn P;

        EndZoom();
		CameraDist = Default.CameraDist;
        FOVAngle = DesiredFOV;
        bFire = 0;
        bAltFire = 0;

        if ( Pawn != None )
        {
       	    if ( Vehicle(Pawn) != None )
	    		Pawn.StopWeaponFiring();

			Pawn.TurnOff();
			Pawn.bSpecialHUD = false;
            Pawn.SimAnim.AnimRate = 0;
            if ( Pawn.Weapon != None )
			{
				Pawn.Weapon.StopFire(0);
				Pawn.Weapon.StopFire(1);
				Pawn.Weapon.bEndOfRound = true;
			}
        }

        bFrozen = true;
		bBehindView = true;

        if ( !bFixedCamera )
            FindGoodView();

        SetTimer(5, false);
        ForEach DynamicActors(class'Pawn', P)
        {
			if ( P.Role == ROLE_Authority )
				P.RemoteRole = ROLE_DumbProxy;
			P.TurnOff();
        }
		StopForceFeedback();

    }

    // Between rounds (Onslaught, Assault) stock refuses both switches:
    // GameInfo.BecomeSpectator and AllowBecomeActivePlayer test IsInState('RoundEnded').
    // Ask the gametype from RoundEndedSwitch instead, so every other rule it has
    // (capacity, lives, bots, stats) still applies, then come back here.  The player
    // waits out the round end like everyone else and the round reset puts them in:
    // PlayerController.Reset sends spectators to Spectating, and the gametype restarts
    // everyone else.
    function BecomeSpectator()
    {
        local Pawn OldPawn;
        local Actor OldView;

        if (Role < ROLE_Authority || Level.Game == None || PlayerReplicationInfo == None
            || PlayerReplicationInfo.bOnlySpectator)
            return;

        OldPawn = Pawn;
        OldView = ViewTarget;
        GotoState('RoundEndedSwitch');
        Global.BecomeSpectator();

        // ServerSpectate moved the camera to another player.  Keep the round end view
        // (the destroyed core) that everyone else still has.
        if (PlayerReplicationInfo.bOnlySpectator && OldView != None && OldView != OldPawn
            && !OldView.bDeleteMe)
        {
            SetViewTarget(OldView);
            ClientSetViewTarget(OldView);
        }
        GotoState('RoundEnded');
    }

    // Same steps as PlayerController.BecomeActivePlayer, except the player isn't
    // spawned now: the round reset spawns them with everyone else.
    function BecomeActivePlayer()
    {
        if (Role < ROLE_Authority || Level.Game == None || PlayerReplicationInfo == None
            || !PlayerReplicationInfo.bOnlySpectator)
            return;

        GotoState('RoundEndedSwitch');
        if (Level.Game.AllowBecomeActivePlayer(self))
        {
            FixFOV();
            PlayerReplicationInfo.bOnlySpectator = false;
            Level.Game.NumSpectators--;
            Level.Game.NumPlayers++;
            if (Level.Game.GameStats != None)
                Level.Game.GameStats.ConnectEvent(PlayerReplicationInfo);
            PlayerReplicationInfo.Reset();
            Adrenaline = 0;
            BroadcastLocalizedMessage(Level.Game.GameMessageClass, 1, PlayerReplicationInfo);
            if (Level.Game.bTeamGame)
                Level.Game.ChangeTeam(self, Level.Game.PickTeam(int(GetURLOption("Team")), None), false);
            ClientBecameActivePlayer();
            SpecVoiceTeam();
        }
        GotoState('RoundEnded');
    }
}

// Holds the controller for the length of one RoundEnded.BecomeSpectator or
// BecomeActivePlayer call on the server, so GameInfo doesn't see the RoundEnded state.
// Nothing else runs while it's in here.
state RoundEndedSwitch
{
}

//====================================
// Stats / Hitsounds
//====================================

simulated function DamageIndicatorHit(int Damage, actor injured, pawn instigatedBy)
{
    // bHitContact used to be set here from a FastTrace per hit, but nothing reads it.
    HitDamage += Damage;
    HitDamageActor = injured;
}

simulated function bool IsGroupedDamageType(class<DamageType> DamageType)
{
    return DamageType == class'DamTypeFlakChunk' 
        || DamageType == class'DamTypeFlakShell' 
        || DamageType == class'DamTypeRocket'
        || DamageType == class'DamTypeRocketHoming'
        || DamageType == class'DamTypeSniperShot';
}

// both stat/hitsound
simulated function ReceiveHit(class<DamageType> DamageType, int Damage, pawn Injured, pawn instigatedBy)
{
    if(Level.NetMode==NM_DedicatedServer)
        return;

    if(Injured!=None && Injured.Controller!=None && Injured.Controller==Self)
        RegisterSelfHit(DamageType, Damage);
    else if(Injured.GetTeamNum()==255 || (Injured.GetTeamNum() != GetTeamNum()))
    {
        RegisterEnemyHit(DamageType, Damage);
        DamageIndicatorHit(Damage, injured, instigatedBy);
        PlayHitSoundFor(DamageType, Damage, Injured, true);
    }
    else
    {
        RegisterTeammateHit(DamageType, Damage);
        DamageIndicatorHit(-Damage, injured, instigatedBy);
        PlayHitSoundFor(DamageType, Damage, Injured, false);
    }
}

// Hit sound for ReceiveHit. Plays exactly what the old inline checks did, but tests the
// cheap conditions first: LineOfSightTo (native, up to 4 traces) runs at most once, and
// not at all when hit sounds are off or the result can't change what is played.
simulated function PlayHitSoundFor(class<DamageType> DamageType, int Damage, Pawn Injured, bool bEnemy)
{
    local bool bSkipLOS;

    // Every path below ends in PlayEnemyHitSound/PlayTeammateHitSound (grouped sounds via
    // PlayerTick's DelayedHitSound), which do nothing while hit sounds are off.
    if(!Settings.bEnableHitSounds || IsIgnoredDamageSound(DamageType))
        return;

    bSkipLOS = RepInfo==None || RepInfo.EnableHitSoundsMode==2;

    if(Settings.bCPMAStyleHitsounds && IsGroupedDamageType(DamageType))
    {
        if(bSkipLOS || LineOfSightTo(Injured))
            GroupDamageSound(Damage, bEnemy);
        // Out of sight: the old fallback re-tested LOS (still false), so only hitscan plays.
        else if(IsHitScan(DamageType))
        {
            if(bEnemy)
                PlayEnemyHitSound(Damage);
            else
                PlayTeammateHitSound(Damage);
        }
        return;
    }

    // The sound functions return at once while the tween runs, so skip the trace too.
    if(LastHitSoundTime > Level.TimeSeconds)
        return;

    if(bSkipLOS || IsHitScan(DamageType) || LineOfSightTo(Injured))
    {
        if(bEnemy)
            PlayEnemyHitSound(Damage);
        else
            PlayTeammateHitSound(Damage);
    }
}

simulated function ServerReceiveHit(class<DamageType> DamageType, int Damage, pawn Injured, pawn instigatedBy)
{
    if(Injured!=None && Injured.Controller!=None && Injured.Controller==Self)
        ServerRegisterSelfHit(DamageType, Damage);
    else if(Injured.GetTeamNum()==255 || (Injured.GetTeamNum() != GetTeamNum()))
        ServerRegisterEnemyHit(DamageType, Damage);
    else
        ServerRegisterTeammateHit(DamageType, Damage);
}

simulated function bool IsHitScan(class<DamageType> DamageType)
{
    return
        DamageType == Class'XWeapons.DamTypeSuperShockBeam' ||
        DamageType == Class'XWeapons.DamTypeLinkShaft' ||
        DamageType == Class'XWeapons.DamTypeSuperShockBeam' ||
        DamageType == Class'XWeapons.DamTypeSniperShot' ||
        DamageType == Class'XWeapons.DamTypeMinigunBullet' ||
        DamageType == Class'XWeapons.DamTypeShockBeam' ||
        DamageType == Class'XWeapons.DamTypeAssaultBullet' ||
        DamageType == Class'XWeapons.DamTypeShieldImpact' ||
        DamageType == Class'XWeapons.DamTypeMinigunAlt' ||
        DamageType == Class'DamTypeSniperHeadShot' ||
        DamageType == Class'DamTypeClassicHeadshot' ||
        DamageType == Class'DamTypeClassicSniper';
}

simulated function bool IsIgnoredDamageSound(class<DamageType> DamageType)
{
    local int i, n;
    local string DamName;

    if(DamageType == none)
        return false;

    // Read the default array in place instead of copying it on every hit.
    n = class'MutUTComp'.default.IgnoredHitSounds.Length;
    if(n == 0)
        return false;

    DamName = string(DamageType.Name);
    for(i=0; i<n; i++)
    {
        if(DamName == class'MutUTComp'.default.IgnoredHitSounds[i])
            return true;
    }

    return false;
}

// only stats
simulated function ReceiveStats(class<DamageType> DamageType, int Damage, pawn Injured)
{
    if(Level.NetMode==NM_DedicatedServer)
        return;
    if(Injured.Controller!=None && Injured.Controller==Self)
        RegisterSelfHit(DamageType, Damage);

    else if(Injured.GetTeamNum()==255 || (Injured.GetTeamNum() != GetTeamNum()))
    {
        RegisterEnemyHit(DamageType, Damage);
    }
    else
    {
        RegisterTeammateHit(DamageType, Damage);
    }
}

simulated function ClientGroupDamageSound(int Damage, bool bEnemy)
{
    GroupDamageSound(Damage, bEnemy);
}

simulated function GroupDamageSound(int Damage, bool bEnemy)
{
    bWaitingOnGrouping=True;
    bWaitingEnemy = bEnemy;
    DelayedDamageTotal +=Damage;
    WaitingOnGroupingTime = Level.TimeSeconds+0.030;
}

simulated function DelayedHitSound(int Damage, bool bEnemy)
{
    if (bEnemy)
        PlayEnemyHitSound(Damage);
    else
        PlayTeammateHitSound(Damage);
    DelayedDamageTotal=0;
}

// only hitsound, LOS check done i9n gamerules
simulated function ReceiveHitSound(int Damage, byte iTeam)
{
    if (Level.NetMode==NM_DedicatedServer)
        return;
//    if (bBehindView)
//        return;
    if (iTeam==1)
        PlayEnemyHitSound(Damage);
    else if (iTeam==2)
        PlayTeammateHitSound(Damage);
}

// Server, after the first hit of a shot whose client sent what its own trace hit (shock
// beam, super shock, lightning gun, classic sniper, and link beam hits from a client with
// Hit Mismatch Sound on). bHitCounted was cleared before that hit. Tells the client when it
// saw an enemy hit that didn't count, or a miss that damaged an enemy. Hitting a different
// enemy than the client saw is not a mismatch: a hit sound still plays. Neither is a hit on
// an enemy already dead on the server (Pawn.Died sets Health <= 0), e.g. killed by someone
// else just before: the client couldn't know yet.
function CheckHitMismatch(bool bBelievesHit, Actor BelievedHitActor, Actor Other)
{
    local Pawn P;

    if(bHitCounted && IsEnemyPawn(Pawn(Other)))
    {
        if(!bBelievesHit)
            ClientHitMismatch(false);
    }
    else if(bBelievesHit)
    {
        P = Pawn(BelievedHitActor);
        // A pawn with no controller that the server hit too may pass its damage on to
        // something that isn't a pawn (e.g. OnslaughtSpecials2's link beam catchers, which
        // are Vehicles feeding a power node), so the damage can count without NetDamage
        if(IsEnemyPawn(P) && P.Health > 0 && (P.Controller != None || Other != P))
            ClientHitMismatch(true);
    }
}

// The enemy test the hit sounds use (ReceiveHit)
function bool IsEnemyPawn(Pawn P)
{
    return P != None && P != Pawn && (P.GetTeamNum() == 255 || P.GetTeamNum() != GetTeamNum());
}

// Client: the server and this client disagreed on a hit (see CheckHitMismatch).
// bServerMissed: this client saw a hit the server didn't count (Denied1); otherwise this
// client saw a miss the server hit (J_MouseOver). Only with hit sounds on, as the menu
// shows it. SLOT_None, so it doesn't cut off a hit sound that arrives with it.
simulated function ClientHitMismatch(bool bServerMissed)
{
    if(Settings == None || !Settings.bHitMismatchSound || !Settings.bEnableHitSounds
        || ViewTarget == None || (RepInfo != None && RepInfo.EnableHitSoundsMode == 0))
        return;

    if(bServerMissed)
        ViewTarget.PlaySound(sound'MenuSounds.Denied1', SLOT_None, Settings.HitSoundVolume);
    else
        ViewTarget.PlaySound(sound'MenuSounds.J_MouseOver', SLOT_None, Settings.HitSoundVolume);
}

simulated function RegisterSelfHit(class<DamageType> DamageType, int Damage)
{
}

simulated function ServerRegisterSelfHit(class<DamageType> DamageType, int Damage)
{
}


// Flattens CustomWepTypes once. Reading CustomWepTypes[j].DamType[k] copies the whole
// 7-string struct on every access, so per-hit matching uses these arrays instead.
simulated function BuildCustomWepIndex()
{
    local int j, k, n;
    local DamTypeGrouping G;

    for(j=0; j<CustomWepTypes.Length; j++)
    {
        G = CustomWepTypes[j];
        CustomWepGroupName[j] = G.WepName;
        for(k=0; k<ArrayCount(G.DamType); k++)
        {
            if(G.DamType[k] != "")
            {
                n = CustomDamTypeCaps.Length;
                CustomDamTypeCaps[n] = Caps(G.DamType[k]);
                CustomDamTypeGroup[n] = j;
            }
        }
    }
    bCustomWepIndexBuilt = true;
}

simulated function RegisterEnemyHit(class<DamageType> DamageType, int Damage)
{
    local int i, f;
    local string DamCaps, StatName;
    local array<int> Matched;

    if (DamageType==None)
        return;

    DamG+=Damage;
    for(i=0; i<=14; i++)
    {
        if (DamageType==WepStatDamTypesPrim[i])
        {
            NormalWepStatsPrim[i].Hits +=1;
            NormalWepStatsPrim[i].Damage+=Damage;
            return;
        }
        else if (DamageType==WepStatDamTypesAlt[i])
        {
            NormalWepStatsAlt[i].Hits +=1;
            NormalWepStatsAlt[i].Damage+=Damage;
            return;
        }
        //Hack DamageTypes(more than 1, currently only sniper)
        else if (DamageType==class'DamTypeSniperHeadShot' || DamageType==class'DamTypeClassicHeadshot' || DamageType==class'DamTypeClassicSniper')
        {
            NormalWepStatsPrim[5].Hits +=1;
            NormalWepStatsPrim[5].Damage+=Damage;

            if (DamageType!=class'DamTypeClassicSniper')
            {
                NormalWepStatsAlt[5].Hits +=1;
            }
            return;
        }
    }
    //Custom weapon Stats
    // The groups whose damage-type names occur in this damage type's path (case-insensitive
    // substring, as InStrNonCaseSensitive did), found once per hit in CustomWepTypes order.
    if(!bCustomWepIndexBuilt)
        BuildCustomWepIndex();
    DamCaps = Caps(string(DamageType));
    for(f=0; f<CustomDamTypeCaps.Length; f++)
        if(InStr(DamCaps, CustomDamTypeCaps[f]) != -1)
            Matched[Matched.Length] = CustomDamTypeGroup[f];

    for(i=0; i<CustomWepStats.Length; i++)
    {
        StatName = CustomWepStats[i].WepName;
        if(StatName!="")
        {
            for(f=0; f<Matched.Length; f++)
            {
                if(CustomWepGroupName[Matched[f]]~=StatName)
                {
                    CustomWepStats[i].Hits+=1;
                    CustomWepStats[i].Damage+=Damage;
                    return;
                }
            }
        }
        if (DamageType==CustomWepStats[i].DamageType)
        {
            CustomWepStats[i].Hits+=1;
            CustomWepStats[i].Damage+=Damage;
            return;
        }

    }

    i=CustomWepStats.Length+1;
    CustomWepStats.Length=i;
    // The last matching group names the new entry, as before.
    if(Matched.Length > 0)
        CustomWepStats[i-1].WepName=CustomWepGroupName[Matched[Matched.Length-1]];
    CustomWepStats[i-1].DamageType=DamageType;
    CustomWepStats[i-1].Damage=Damage;
    CustomWepStats[i-1].Hits=1;
}

simulated function ServerRegisterEnemyHit(class<DamageType> DamageType, int Damage)
{
    local int i;
    if (DamageType==None || UTCompPRI==None)
        return;

    UTCompPRI.DamG+=Damage;
    for(i=0; i<=14; i++)
    {
        if(DamageType==WepStatDamTypesPrim[i])
        {
            UTCompPRI.NormalWepStatsPrimHit[i] +=1;
            UTCompPRI.NormalWepStatsPrimDamage[i]+=Damage;
            return;
        }
        else if(DamageType==WepStatDamTypesAlt[i])
        {
            UTCompPRI.NormalWepStatsAltHit[i] +=1;
            UTCompPRI.NormalWepStatsAltDamage[i]+=Damage;
            return;
        }
        //Hack DamageTypes(more than 1, currently only sniper)
        else if(DamageType==class'DamTypeSniperHeadShot' || DamageType==class'DamTypeClassicHeadshot' || DamageType==class'DamTypeClassicSniper')
        {
            UTCompPRI.NormalWepStatsPrimHit[5] +=1;
            UTCompPRI.NormalWepStatsPrimDamage[5]+=Damage;

            if(DamageType!=class'DamTypeClassicSniper')
            {
                UTCompPRI.NormalWepStatsAltHit[5] +=1;
            }
            return;
        }
    }
}


exec function StatMine()
{
    if(PlayerReplicationInfo == None || !PlayerREplicationInfo.bOnlySpectator)
        currentStatDraw=UTCompPRI;
    else
        StatSpec();
}

exec function StatSpec()
{
    if (viewTarget==none)
    {
        StatNext();
        return;
    }
    if (ViewTarget.IsA('Pawn') && Pawn(ViewTarget).PlayerReplicationInfo!=None
        && !Pawn(ViewTarget).PlayerReplicationInfo.bBot
    ) {
        currentStatDraw =  class'UTComp_Util'.static.GetUTCompPRI(Pawn(ViewTarget).PlayerReplicationInfo);
    }

    if (currentStatDraw == None)
        StatNext();
    else
        RequestStats(currentStatDraw);
}

exec function StatNext()
{
    local utcomp_PRI upri;
    local playerreplicationinfo pri;
    local bool buseNext;
    local int i;
    local utcomp_pri startPRI;

    if (gameREplicationInfo == None)
        return;

    startPRI = currentStatDraw;

    if (currentStatDraw == None)
    {
        for (i = 0; i < GameReplicationInfo.PRIArray.length; i++)
        {
            pri = GameReplicationInfo.PRIArray[i];
            uPRI = class'UTComp_Util'.static.GetUTCompPRI(GameReplicationInfo.PRIArray[i]);
            if (uPRI!=None && uPRI!=UTCompPRI && !PRI.bBot && !pri.bOnlySpectator)
            {
                currentStatDraw=uPRI;
                break;
            }
        }
    }
    else
    {
        for (i = 0; i < GameReplicationInfo.PRIArray.length; i++)
        {
            uPRI = class'UTComp_Util'.static.GetUTCompPRI(GameReplicationInfo.PRIArray[i]);
            pri = GameReplicationInfo.PRIArray[i];
            if (bUseNext && !PRI.bBot && !pri.bOnlySpectator)
            {
                currentStatDraw=uPRI;
                bUseNext=false;
                break;
            }
            if(currentStatDraw==uPRI)
                bUseNext=true;
        }

        if(bUseNext)
        {
            for (i = 0; i < GameReplicationInfo.PRIArray.length; i++)
            {
                uPRI = class'UTComp_Util'.static.GetUTCompPRI(GameREplicationInfo.PRIArray[i]);
                pri = GameREplicationInfo.PRIArray[i];
                if (!PRI.bBot && !pri.bOnlySpectator)
                    currentStatDraw=uPRI;
                break;
            }
        }
    }

    if (startPRI != None && currentStatDraw == startPRI)
    {
        currentStatDraw=none;
        StatNext();
        return;
    }
    if (UTCompPRI != currentStatDraw && currentStatDraw != None)
        RequestStats(currentStatDraw);
}

/**
  This is called in on the server. It thens executes SendCTFStats on the client that requested the stats.
  */
simulated function RequestCTFStats(UTComp_PRI uPRI)
{
    local string S;

    if (uPRI == None)
        return;

    S = uPRI.FlagGrabs@uPRI.FlagCaps@uPRI.FlagPickups@uPRI.FlagKills@uPRI.FlagSaves@uPRI.FlagDenials@uPRI.Assists@uPRI.Covers@uPRI.CoverSpree@uPRI.Seals@uPRI.SealSpree@uPRI.DefKills;
    SendCTFStats(S, uPRI);
}

/**
  Receives S from the server and sets the values to the local uPRI in order to display the stats.
  */
simulated function SendCTFStats(string S, UTComp_PRI uPRI)
{
    local array<string> parts;

    Split(S, " ", Parts);

    uPRI.FlagGrabs=int(Parts[0]);
    uPRI.FlagCaps=int(Parts[1]);
    uPRI.FlagPickups=int(Parts[2]);
    uPRI.FlagKills=int(Parts[3]);
    uPRI.FlagSaves=int(Parts[4]);
    uPRI.FlagDenials=int(Parts[5]);
    uPRI.Assists=int(Parts[6]);
    uPRI.Covers=int(Parts[7]);
    uPRI.CoverSpree=int(Parts[8]);
    uPRI.Seals=int(Parts[9]);
    uPRI.SealSpree=int(Parts[10]);
    uPRI.DefKills=int(Parts[11]);
}

simulated function RequestStats(UTComp_PRI uPRI)
{
    local string S;
    local int i;

    if(uPRI == None)
        return;
    S="";
    for(i=0; i<ArrayCount(uPRI.NormalWepStatsPrimHit); i++)
    {
        if(i==0)
            S=S$uPRI.NormalWepStatsPrimHit[i];
        else
            S=S@uPRI.NormalWepStatsPrimHit[i];
    }
    SendHitPrim(S, uPRI);

    S="";
    for(i=0; i<ArrayCount(uPRI.NormalWepStatsAltHit); i++)
    {
        if(i==0)
            S=S$uPRI.NormalWepStatsAltHit[i];
        else
            S=S@uPRI.NormalWepStatsAltHit[i];
    }
    SendHitAlt(S, uPRI);

    S="";
    for(i=0; i<ArrayCount(uPRI.NormalWepStatsPrim); i++)
    {
        if(i==0)
            S=S$uPRI.NormalWepStatsPrim[i];
        else
            S=S@uPRI.NormalWepStatsPrim[i];
    }
    SendFiredPrim(S, uPRI);

    S="";
    for(i=0; i<ArrayCount(uPRI.NormalWepStatsAlt); i++)
    {
        if(i==0)
            S=S$uPRI.NormalWepStatsAlt[i];
        else
            S=S@uPRI.NormalWepStatsAlt[i];
    }
    SendFiredAlt(S, uPRI);

    S="";
    for(i=0; i<ArrayCount(uPRI.NormalWepStatsPrimDamage); i++)
    {
        if(i==0)
            S=S$uPRI.NormalWepStatsPrimDamage[i];
        else
            S=S@uPRI.NormalWepStatsPrimDamage[i];
    }
    SendDamagePrim(S, uPRI);

    S="";
    for(i=0; i<ArrayCount(uPRI.NormalWepStatsAltDamage); i++)
    {
        if(i==0)
            S=S$uPRI.NormalWepStatsAltDamage[i];
        else
            S=S@uPRI.NormalWepStatsAltDamage[i];
    }
    SendDamageAlt(S, uPRI);

    SendDamageGR(uPRI.damG,uPRI.damR, uPRI);

    S = uPRI.PickedUpFifty@uPRI.PickedUpHundred@uPRI.PickedUpAmp@uPRI.PickedUpVial@uPRI.PickedUpHealth@uPRI.PickedUpKeg@uPRI.PickedUpAdren;
    sendPickups(S,uPRI);
}

simulated function SendPickups(string S, UTComp_PRI uPRI)
{
    local array<string> parts;
    //log("getting pickups");

    Split(S, " ", Parts);

    uPRI.PickedUpFifty=int(Parts[0]);
    uPRI.PickedUpHundred=int(Parts[1]);
    uPRI.PickedUpAmp=int(Parts[2]);
    uPRI.PickedUpVial=int(Parts[3]);
    uPRI.PickedUpHealth=int(Parts[4]);
    uPRI.PickedUpKeg=int(Parts[5]);
    uPRI.PickedUpAdren=int(Parts[6]);
}

simulated function SendDamageGR(int damageG, int damageR, UTComp_PRI uPRI)
{

    uPRI.damG = damageG;
    uPRI.damR = damageR;
}


simulated function SendHitPrim(string S, utcomp_PRI uPRI)
{
    local int i;
    local array<string> parts;

    Split(S," ", parts);
    for(i=0; i<Parts.length; i++)
    {
        uPRI.NormalWepStatsPrimHit[i]=int(Parts[i]);
    }
}

simulated function SendHitAlt(string S, utcomp_PRI uPRI)
{
    local int i;
    local array<string> parts;

    Split(S," ", parts);
    for(i=0; i<Parts.length; i++)
    {
        uPRI.NormalWepStatsAltHit[i]=int(Parts[i]);
    }
}


simulated function SendFiredPrim(string S, utcomp_PRI uPRI)
{
    local int i;
    local array<string> parts;

    Split(S," ", parts);
    for(i=0; i<Parts.length; i++)
    {
        uPRI.NormalWepStatsPrim[i]=int(Parts[i]);
    }
}

simulated function SendFiredAlt(string S, utcomp_PRI uPRI)
{
    local int i;
    local array<string> parts;

    Split(S," ", parts);
    for(i=0; i<Parts.length; i++)
    {
        uPRI.NormalWepStatsAlt[i]=int(Parts[i]);
    }
}


simulated function SendDamagePrim(string S, utcomp_PRI uPRI)
{
    local int i;
    local array<string> parts;

    Split(S," ", parts);
    for(i=0; i<Parts.length; i++)
    {
        uPRI.NormalWepStatsPrimDamage[i]=int(Parts[i]);
    }
}

simulated function SendDamageAlt(string S, utcomp_PRI uPRI)
{
    local int i;
    local array<string> parts;

    Split(S," ", parts);
    for(i=0; i<Parts.length; i++)
    {
        uPRI.NormalWepStatsAltDamage[i]=int(Parts[i]);
    }
}

exec function StatPrev()
{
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


simulated function AssignStatNames()
{
    local int i;
    NormalWepStatsPrim.Length=15;
    NormalWepStatsAlt.Length=15;
    for(i=0; i<15; i++)
    {
        NormalWepStatsPrim[i].WepName=WepStatNames[i];
        NormalWepStatsAlt[i].WepName=WepStatNames[i];
    }
}

simulated function UpdatePercentages()
{
    local int i;
    if(UTCompPRI==None)
        return;
    for(i=0; i<NormalWepStatsPrim.Length; i++)
    {
        if(UTCompPRI.NormalWepStatsPrim[i]>0)
            NormalWepStatsPrim[i].Percent=float(NormalWepStatsPrim[i].Hits)/float(UTCompPRI.NormalWepStatsPrim[i])*100.0;
    }
    for(i=0; i<NormalWepStatsPrim.Length; i++)
        if(UTCompPRI.NormalWepStatsAlt[i]>0)
            NormalWepStatsAlt[i].Percent=float(NormalWepStatsAlt[i].Hits)/float(UTCompPRI.NormalWepStatsAlt[i])*100.0;
}

simulated function SyncPRI()
{
    local int i;
    if(UTCompPRI==None)
        return;

    for(i=0; i<15; i++)
    {
        UTCompPRI.NormalWepStatsPrimHit[i]=NormalWepStatsPrim[i].Hits;
        UTCompPRI.NormalWepStatsPrimPercent[i]=NormalWepStatsPrim[i].Percent;
        UTCompPRI.NormalWepStatsAltHit[i]=NormalWepStatsAlt[i].Hits;
        UTCompPRI.NormalWepStatsAltPercent[i]=NormalWepStatsAlt[i].Percent;
    }
}

simulated function RegisterTeammateHit(class<DamageType> DamageType, int Damage)
{
}

simulated function ServerRegisterTeammateHit(class<DamageType> DamageType, int Damage)
{
}

simulated function PlayEnemyHitSound(int Damage)
{
    local float HitSoundPitch;

    if (!Settings.bEnableHitSounds || LastHitSoundTime>Level.TimeSeconds)
        return;

    LastHitSoundTime = Level.TimeSeconds + HITSOUNDTWEENTIME;

    HitSoundPitch = 1.0;
    if (Settings.bCPMAStyleHitSounds)
        HitSoundPitch = Settings.CPMAPitchModifier * 30.0 / Damage;

    if (LoadedEnemySound == none)
    {
        LoadedEnemySound = Sound(DynamicLoadObject(Settings.EnemySound, class'Sound', True));
        if(LoadedEnemySound == none)
        {
            LoadedEnemySound = DefaultEnemySound;
        }
    }

    if (ViewTarget != None)
        ViewTarget.PlaySound(LoadedEnemySound,,Settings.HitSoundVolume,,,HitSoundPitch);
}

simulated function PlayTeammateHitSound(int Damage)
{
    local float HitSoundPitch;

    if (!Settings.bEnableHitSounds || LastHitSoundTime>Level.TimeSeconds)
        return;

    LastHitSoundTime = Level.TimeSeconds + HITSOUNDTWEENTIME;

    HitSoundPitch = 1.0;
    if (Settings.bCPMAStyleHitSounds)
        HitSoundPitch = Settings.CPMAPitchModifier * 30.0 / Damage;

    if (LoadedFriendlySound == none)
    {
        LoadedFriendlySound = Sound(DynamicLoadObject(Settings.FriendlySound, class'Sound', True));
        if(LoadedFriendlySound == none)
        {
            LoadedFriendlySound = DefaultFriendlySound;
        }
    }

    if (ViewTarget != None)
        ViewTarget.PlaySound(LoadedFriendlySound,,Settings.HitSoundVolume,,,HitSoundPitch);
}

simulated function ClientPlayEndGameSound(string SoundName)
{
    local Sound LoadedSound;

    if(SoundName == "")
        return;

    LoadedSound = Sound(DynamicLoadObject(SoundName, class'Sound', true));
    if(LoadedSound == None)
    {
        Log("Could not load end-game sound" @ SoundName, 'UTComp');
        return;
    }

    ClientPlaySound(LoadedSound);
}

exec function myMenu()
{
    if (UTCompPRI.CurrentVoteID==255 ||( Playerreplicationinfo.bonlyspectator && !IsInState('GameEnded')))
        ClientOpenMenu(UTCompMenuClass);
    else
        ClientOpenMenu(UTCompVotingMenuClass);
}

exec function OpenVoteMenu()
{
    ClientOpenMenu(UTCompVotingMenuClass);
}

exec function SetVolume(float f)
{
    ConsoleCommand("set alaudio.alaudiosubsystem soundvolume "$f);
}

exec function Echo(string S)
{
    ClientMessage(""$S);
}

function ServerSpecViewGoal()
{
    local actor NewGoal;

    if(!IsCoaching())
    {
        bSpecingViewGoal = true;
        super.ServerSpecViewGoal();
    }

    if ( PlayerReplicationInfo.bOnlySpectator && IsInState('Spectating') )
    {
        NewGoal = Level.Game.FindSpecGoalFor(PlayerReplicationInfo,0);
        if (NewGoal!=None)
        {
            if(Pawn(NewGoal)!=None && ((Pawn(NewGoal).GetTeamNum() == 1 && IsCoachingBlue()) || (Pawn(NewGoal).GetTeamNum() == 0 && IsCoachingRed())))
            {
                SetViewTarget(NewGoal);
                ClientSetViewTarget(NewGoal);
                //bBehindView = true; //bChaseCam;
            }
        }
    }
}

function ServerViewSelf()
{
  bSpecingViewGoal = false;
  Super.ServerViewSelf();
}

exec function voteyes()
{
    if(UTCompPRI!=None && UTCompPRI.CurrentVoteID!=255)
    {
        UTCompPRI.Vote=1;
        UTCompPRI.SetVoteMode(1);
        if(PlayerReplicationInfo!=None && (!PlayerReplicationInfo.bOnlySpectator || PlayerReplicationInfo.bAdmin) && Level.TimeSeconds > LastBroadcastVoteTime)
        {
            BroadcastVote(True);
            LastBroadcastVoteTime=Level.TimeSeconds + 5.0;
        }
    }
}

exec function VoteNo()
{
    if(UTCompPRI!=None && UTCompPRI.CurrentVoteID!=255)
    {
        UTCompPRI.Vote=2;
        UTCompPRI.SetVoteMode(2);
        if(PlayerReplicationInfo!=None && (!PlayerReplicationInfo.bOnlySpectator || PlayerReplicationInfo.bAdmin) && Level.TimeSeconds > LastBroadcastVoteTime)
        {
            BroadcastVote(False);
            LastBroadcastVoteTime=Level.TimeSeconds + 5.0;
        }
    }
}

exec function Ready()
{
    if(UTCompPRI!=None)
        UTCompPRI.bIsReady=True;
    UTCompPRI.Ready();
    if(PlayerReplicationInfo!=None && !PlayerReplicationInfo.bOnlySpectator)
    {
        PlayerReplicationInfo.bReadyToPlay=true;
        if(Level.TimeSeconds > LastBroadcastReadyTime)
        {
            LastBroadcastReadyTime=5.0+Level.TimeSeconds;
            BroadcastReady(True);
        }
    }
}

exec function NotReady(optional bool bSilent)
{
    if(UTCompPRI!=None)
        UTCompPRI.bIsReady=False;
    UTCompPRI.NotReady();
    if(PlayerReplicationInfo!=None && !PlayerReplicationInfo.bOnlySpectator)
    {
        PlayerReplicationInfo.bReadyToPlay=false;
        if(!bSilent && Level.TimeSeconds > LastBroadcastReadyTime)
        {
            LastBroadcastReadyTime=5.0+Level.TimeSeconds;
            BroadcastReady(False);
        }
    }
}

exec function NextNode()
{
    if (IsCoaching())
        return;
    ServerFindNextNode();
}

exec function PrevNode()
{
    if (IsCoaching())
        return;
    ServerFindPrevNode();
}

exec function Node(int k)
{
    if (IsCoaching())
        return;
    ServerGotoNode(k+1);
}

exec function Core(int k)
{
    if (IsCoaching())
        return;
    k=Max(k, 1);
    k=Min(k, 2);
    ServergotoNode(k-1);
}

exec function bool NextRedPlayer()
{
    if (IsCoaching() && !IsCoachingRed())
        return false;
    return(ServerNextPlayer(0));
}

exec function bool NextBluePlayer()
{
    if (IsCoaching() && !IsCoachingBlue())
        return false;

    return(ServerNextPlayer(1));
}

exec function GoToPlayer(int k)
{
    if (IsCoaching())
        return ;
    ServerGoToPlayer(k-1);
}

function ServerGoToTarget(Actor a)
{
    local rotator R;

    bSpecingViewGoal = false;

    if (a.IsA('PlayerReplicationInfo'))
        ServerSetViewTarget(a.Owner);
    else
    {
        bBehindView = true;
        ServerSetViewTarget(a);
        ClientSetBehindview(true);
        if (a.IsA('Pickup'))
        {
            R = Pickup(a).PickUpBase.rotation;
            R.Yaw += 90*182.0444;
            R.Pitch -= 15*182.0444;
        }
        else
            R = CalcViewRotation;

        ClientSetLocation(CalcViewLocation, R);
    }
}

function bool ServerNextPlayer(int teamindex)
{
    local int k;
    local controller C;
    local array<Controller> RedPlayers;

    for(C=Level.ControllerList; c!=None; C=C.NextController)
    {
      if(C.PlayerReplicationInfo !=None && C.PlayerReplicationInfo.Team !=None && C.PlayerReplicationInfo.Team.TeamIndex==teamindex)
      RedPlayers[RedPlayers.Length]=C;
    }
    for(k=0; k<RedPlayers.Length; k++)
    {
        if(RedPlayers[k]==LastViewedController)
        {
            if(k==RedPlayers.Length-1)
            {
                ServerSetViewTarget(RedPlayers[0]);
                LastViewedController=RedPlayers[0];
                if(IsCoaching())
                {
                    ClientSetBehindview(False);
                    bBehindView=False;
                }
                return true;
            }
            else
            {
                ServerSetViewTarget(RedPlayers[k+1]);
                LastViewedController=RedPlayers[k+1];
                if (IsCoaching())
                {
                    ClientSetBehindview(False);
                    bBehindView=False;
                }
                return true;
            }
        }
    }
    if(RedPlayers.Length>0)
    {
        ServerSetViewTarget(RedPlayers[0]);
        LastViewedController=RedPlayers[0];
        if(IsCoaching())
        {
            ClientSetBehindview(False);
            bBehindView=False;
        }
        return true;
    }
    else
    {
        return false;
    }
}

exec function GoToItem(string CmdLine)
{
    local string pickup;
    local string team;
    local class<Pickup> pickupClass;
    local int teamNum;

    teamNum = -1;

    if (IsCoaching())
        return;

    if (!Divide(CmdLine," ", pickup, team))
        pickup = CmdLine;


    if(pickup ~= "50" || pickup ~= "Small" || pickup ~= "50a")
        pickupClass = class'XPickups.ShieldPack';
    else if(pickup ~= "100" || pickup ~= "100a" || pickup ~= "Large" || pickup ~="Big")
        pickupClass = class'XPickups.SuperShieldPack';
    else if(pickup ~= "DD" || pickup ~= "Amp" || pickup ~= "Double-Damage" || pickup ~= "DoubleDamage")
        pickupClass = class'XPickups.UDamagePack';
    else if (pickup ~= "keg")
        pickupClass = class'XPickups.SuperHealthPack';

    if (pickupClass == None)
        return;

    if (team ~= "0" || team ~= "red")
        teamNum = 0;
    else if (team ~= "1" || team ~= "blue")
        teamNum = 1;

    ServerGoToWepBase(pickupClass, teamNum);
}

function bool IsInZone(Actor a, int team)
{
    local string loc;

    loc = a.Region.Zone.LocationName;

    if (team == 0)
        return (Instr(Caps(loc), "RED" ) != -1);
    else
        return (Instr(Caps(loc), "BLUE") != -1);

    return false;
}

function ServerGoToWepBase(class<Pickup> theClass, int team)
{
    local xPickupBase xPBase;

    foreach allactors(class'xPickupBase', xPBase)
    {
        if (xPBase.PowerUp == theClass)
        {
            ServerSetViewTarget(xPBase);
            break;
        }
    }
}

function ServerGoToPlayer(int k)
{
    local int j;
    local Controller C;
    for(C=Level.ControllerList; C!=None; C=C.NextController)
    {
        if (j==k)
        {
            ServerSetViewTarget(C);
            return;
        }
        j++;
    }
}


function ServerSetViewTarget(actor A)
{
    if(PlayerReplicationInfo.bOnlySpectator==False)
        return;
    SetViewTarget(A);
    ClientSetViewTarget(A);
}

exec function SetSavedSpectateSpeed(float F)
{
    Settings.SavedSpectateSpeed=F;
    SetSpectateSpeed(F);
    SaveSettings();
}

exec function NextSuperWeapon()
{
    if(IsCoaching())
        return;
    ServerGoToNextSuperWeapon();
}


function ServerGoToNextSuperWeapon()
{
    local xWeaponBase xWep;
    local xWeaponBase foundWep;
    local xweaponBase firstWep;
    local bool bfirstactor;

    if(PlayerReplicationInfo.bOnlySpectator==False)
        return;

    foreach AllActors(class'xWeaponBase', xWep)
    {
        if(!bfirstactor && (xWep.WeaponType == class'Redeemer' || xWep.WeaponType == class'Painter'))
        {
            firstWep=xWep;
            bFirstActor=true;
        }
        if(FoundWep !=None && (xWep.WeaponType == class'Redeemer' || xWep.WeaponType == class'Painter') )
        {
            SetViewTarget(xWep);
            ClientSetViewTarget(xWep);
            bBehindView = true;
            OldFoundWep=xWep;
            ClientSetBehindview(True);
            break;
        }
        if (xWep==OldFoundWep)
            FoundWep=xWep;
    }
    if(FoundWep==None && firstWep !=None)
    {
        SetViewTarget(firstWep);
        ClientSetViewTarget(firstWep);
        bBehindView = true;
        OldFoundWep=firstWep;
        ClientSetBehindview(True);
    }
    else if(OldFoundWep !=None)
    {
        SetViewTarget(oldFoundWep);
        ClientSetViewTarget(OldFoundWep);
        bBehindView = true;
        ClientSetBehindview(True);
    }
}


function ServerGoToNode(int k)
{
    if(PlayerReplicationInfo.bOnlySpectator==False || !Level.Game.IsA('ONSOnslaughtGame')
       || k>=ONSOnslaughtGame(Level.Game).PowerCores.Length)
    return;
    SetViewTarget(ONSOnslaughtGame(Level.Game).PowerCores[k]);
    ClientSetViewTarget(ONSOnslaughtGame(Level.Game).PowerCores[k]);
    bBehindView = true;
    OldFoundCore=ONSOnslaughtGame(Level.Game).PowerCores[k];
}

function ServerFindNextNode()
{

    local ONSPowerCore FoundCore;
    local int k;
    if(PlayerReplicationInfo.bOnlySpectator==False)
        return;
    if(!Level.Game.IsA('ONSOnslaughtGame'))
        return;
    for(k=0; k<ONSOnslaughtGame(Level.Game).PowerCores.Length; k++)
    {
        if(ONSOnslaughtGame(Level.Game).PowerCores[k] == OldfoundCore && k<ONSOnslaughtGame(Level.Game).PowerCores.Length-1)
        {
            FoundCore=ONSOnslaughtGame(Level.Game).PowerCores[k+1];
            break;
        }
    }
    if(OldFoundCore==None)
    {
        FoundCore=ONSOnslaughtGame(Level.Game).PowerCores[0];
    }
    if(FoundCore==None)
    {
        FoundCore=ONSOnslaughtGame(Level.Game).PowerCores[0];
    }
    SetViewTarget(FoundCore);
    ClientSetViewTarget(FoundCore);
    bBehindView = true;
    OldFoundCore=FoundCore;
}

function ServerFindPrevNode()
{
    local ONSPowerCore FoundCore;
    local int k;
    if(PlayerReplicationInfo.bOnlySpectator==False)
        return;
    if(!Level.Game.IsA('ONSOnslaughtGame'))
        return;
    for(k=ONSOnslaughtGame(Level.Game).PowerCores.Length-1; k>0; k--)
    {
        if(ONSOnslaughtGame(Level.Game).PowerCores[k] == OldfoundCore && k>0)
        {
            FoundCore=ONSOnslaughtGame(Level.Game).PowerCores[k-1];
            break;
        }
    }
    if(OldFoundCore==None)
    {
        FoundCore=ONSOnslaughtGame(Level.Game).PowerCores[ONSOnslaughtGame(Level.Game).PowerCores.Length-1];
    }
    if(FoundCore==None)
    {
        FoundCore=ONSOnslaughtGame(Level.Game).PowerCores[ONSOnslaughtGame(Level.Game).PowerCores.Length-1];
    }
    SetViewTarget(FoundCore);
    ClientSetViewTarget(FoundCore);
    bBehindView = true;
    OldFoundCore=FoundCore;
}

simulated function bool IsCoaching()
{
    if(UTCompPRI==None)
        UTCompPRI=Class'UTComp_Util'.Static.GetUTCompPRI(PlayerReplicationInfo);

    if(UTCompPRI!=None && UTCompPRI.CoachTeam==255)
        return false;
    return True;
}

simulated function bool IsCoachingRed()
{
    if(UTCompPRI==None)
        UTCompPRI=Class'UTComp_Util'.Static.GetUTCompPRI(PlayerReplicationInfo);
    if(UTCompPRI!=None && UTCompPRI.CoachTeam==0)
        return True;
    return False;
}

simulated function bool IsCoachingBlue()
{
    if(UTCompPRI==None)
        UTCompPRI=Class'UTComp_Util'.Static.GetUTCompPRI(PlayerReplicationInfo);
    if(UTCompPRI!=None && UTCompPRI.CoachTeam==1)
        return True;
    return False;
}

exec function BehindView( bool B )
{

    if ( Level.NetMode == NM_Standalone || Level.Game.bAllowBehindView || Vehicle(Pawn) != None || PlayerReplicationInfo.bOnlySpectator || PlayerReplicationInfo.bOutOfLives || PlayerReplicationInfo.bAdmin || IsA('Admin') )
    {
        if((ViewTarget.IsA('xPawn') && xPAwn(viewtarget).DrivenVehicle==None) && IsCoaching())
            return;
        if ( (Vehicle(Pawn)==None) || (Vehicle(Pawn).bAllowViewChange) )    // Allow vehicles to limit view changes
        {
            ClientSetBehindView(B);
            bBehindView = B;
        }
    }
}

exec function SpecLockRed()
{
    if(RepInfo==None)
        foreach DynamicActors(class'UTComp_ServerReplicationInfo', RepInfo);

    if(UTCompPRI==None)
        UTCompPRI=Class'UTComp_Util'.Static.GetUTCompPRI(PlayerReplicationInfo);

    if (!PlayerReplicationInfo.bOnlySpectator)
    {
        ClientMessage("Sorry, only spectators can spec lock");
        return;
    }
    if (IsCoaching())
    {
        ClientMessage("Sorry, you may only lock to a team once per game. ");
        return;
    }
    if (NextRedPlayer())
    {
        UTCompPRI.SetCoachTeam(0);
        Level.Game.Broadcast(self, PlayerReplicationInfo.PlayerName@"has become a coach for the Red Team.");
        SpecVoiceCoach();
    }
    else
        ClientMessage("Sorry, there are no Red players ingame.  Try again later.");
}

exec function SpecLockBlue()
{
    if(RepInfo==None)
        foreach DynamicActors(class'UTComp_ServerReplicationInfo', RepInfo);

    if(UTCompPRI==None)
        UTCompPRI=Class'UTComp_Util'.Static.GetUTCompPRI(PlayerReplicationInfo);

    if (!PlayerReplicationInfo.bOnlySpectator)
    {
        ClientMessage("Sorry, only spectators can spec lock");
        return;
    }
    if (IsCoaching())
    {
        ClientMessage("Sorry, you may only lock to a team once per game. ");
        return;
    }
    if (NextBluePlayer())
    {
        UTCompPRI.SetCoachTeam(1);
        Level.Game.Broadcast(self, PlayerReplicationInfo.PlayerName@"has become a coach for the Blue Team.");
        SpecVoiceCoach();
    }
    else
        ClientMessage("Sorry, there are no Blue players ingame.  Try again later.");
}

// =====================================================================================================================
//  3374 voice chat registration
// =====================================================================================================================
// 3374 only; 3369 never calls it. 3374's PlayerReplicationInfo.PostNetReceive() calls the local
// player's RegisterVoiceChat() for every PRI that finishes replicating, and xPlayer's version
// runs every time, so each join re-ran AutoJoinVoiceChat(). Its Speak(LastActiveChannel) moved us
// to Public after a TogglePublicChat release, and ServerRequestBanInfo(-1) resent every hash.
// Register once, when our own PRI is ready, as 3369's xPlayer.PostNetReceive() did.
function RegisterVoiceChat()
{
    if (bVoiceChatRegistered || VoiceReplicationInfo == None || PlayerReplicationInfo == None
        || PlayerReplicationInfo.NeedNetNotify())
        return;

    bVoiceChatRegistered = true;
    VoiceReplicationInfo.SetOwner(self);
    if (bVoiceChatEnabled)
        InitializeVoiceChat();
    else
        DisableVoiceChat();
}

// =====================================================================================================================
//  Spectator voice chat (MutUTComp.bSpectatorVoiceChat)
// =====================================================================================================================
// Stock UT2004 never lets someone who connects as a spectator into a voice channel:
// UnrealChatRoom.JoinChannel() rejects bOnlySpectator for every non-private room,
// TeamVoiceReplicationInfo.JoinChannelAt() rejects anyone without a team, and in team games the
// client doesn't even try, since xPlayer.PostNetReceive() waits for a Team spectators never get.
// The native router (UVoiceChannel::AllowVoiceTransmission) only checks the speaker's server-side
// ActiveRoom and the listener's membership, so the server adds spectators itself.

// Public, or the Team room of the team this spectator coaches
simulated function VoiceChatRoom GetSpecVoiceRoom(bool bTeam)
{
    if (VoiceReplicationInfo == None)
        return None;

    if (!bTeam)
        return VoiceReplicationInfo.GetChannelAt(0); // Public is always the first room

    if (UTCompPRI == None)
        UTCompPRI = class'UTComp_Util'.static.GetUTCompPRI(PlayerReplicationInfo);
    if (UTCompPRI == None || UTCompPRI.CoachTeam > 1)
        return None;
    return GetTeamVoiceRoom(UTCompPRI.CoachTeam);
}

// The Team room of one team; None outside team games
simulated function VoiceChatRoom GetTeamVoiceRoom(int Team)
{
    local VoiceChatRoom Room;
    local int i;

    if (TeamVoiceReplicationInfo(VoiceReplicationInfo) == None)
        return None;

    // TeamVoiceReplicationInfo makes Public, Local (unless disabled), then a Team room per team.
    // Checked by bLocal rather than IsTeamChannel(), which takes index 1 for a public room.
    for (i = 1; i < 4; i++)
    {
        Room = VoiceReplicationInfo.GetChannelAt(i);
        if (Room != None && !Room.bLocal && Room.GetTeam() == Team)
            return Room;
    }
    return None;
}

// Server. AddMember() is what ServerJoinVoiceChannel() ends up calling, minus JoinChannel()'s
// spectator checks, and a no-op for a member. No VoiceID < 32 check: 3374 servers hand out IDs
// past 31 (bit VoiceID & 31), and late spectators in a full game get them.
function bool SpecVoiceJoin(VoiceChatRoom Room, bool bTalk)
{
    if (Room == None || PlayerReplicationInfo == None || !PlayerReplicationInfo.bOnlySpectator)
        return false;

    Room.AddMember(PlayerReplicationInfo);

    // ServerSpeak() without the toggle. The client drops ChatRoomMessage() for Public and Team.
    if (bTalk && ActiveRoom != Room)
    {
        ActiveRoom = Room;
        PlayerReplicationInfo.ActiveChannel = Room.ChannelIndex;
        ClientSetActiveRoom(Room.ChannelIndex);
    }
    return true;
}

function bool SpecVoiceAllowed()
{
    if (RepInfo == None)
        foreach DynamicActors(class'UTComp_ServerReplicationInfo', RepInfo)
            break;
    return RepInfo != None && RepInfo.bSpectatorVoiceChat;
}

// Server, from MutUTComp.Timer() a few seconds after a spectator logs in
function SpecVoiceAutoJoin()
{
    // Server-side bVoiceChatEnabled is only cleared by the client's ServerChangeVoiceChatMode(false),
    // i.e. a DM client with VoIP turned off
    if (!bVoiceChatEnabled || !SpecVoiceJoin(GetSpecVoiceRoom(false), ActiveRoom == None))
        return;

    // A team-game spectator's client never ran xPlayer.InitializeVoiceChat(), so it never asked for
    // the players already on the server. Without their hashes, its ChatManager can't mute them.
    if (!PlayerReplicationInfo.bNoTeam)
        ServerRequestBanInfo(-1);
}

// Server, after SpecLockRed/SpecLockBlue: coaches join their team's channel and talk on it
function SpecVoiceCoach()
{
    if (SpecVoiceAllowed())
        SpecVoiceJoin(GetSpecVoiceRoom(true), true);
}

// From the client's UTComp_SpecVoice menu; the stock Join refuses spectators. The team comes
// from the server's own CoachTeam.
function ServerSpecVoiceJoin(bool bTeam, bool bTalk)
{
    if (SpecVoiceAllowed())
        SpecVoiceJoin(GetSpecVoiceRoom(bTeam), bTalk);
}

// From the client's UTComp_SpecVoice menu. Stock RemoveMember() checks IsMember(PRI, true), which
// a negative mask breaks (see UTComp_SpecVoiceMaskFix), so clear the member bit directly.
function ServerSpecVoiceLeave(bool bTeam)
{
    local VoiceChatRoom Room;
    local PlayerReplicationInfo PRI;

    PRI = PlayerReplicationInfo;
    if (!SpecVoiceAllowed() || PRI == None || !PRI.bOnlySpectator)
        return;

    Room = GetSpecVoiceRoom(bTeam);
    if (Room == None)
        return;

    VoiceReplicationInfo.SetMask(Room, Room.GetMask() & ~(1 << (PRI.VoiceID & 31)));
    if (ActiveRoom == Room)
    {
        ActiveRoom = None;
        PRI.ActiveChannel = -1;
        ClientSetActiveRoom(-1);
    }
}

// Server, after a spectator joins the game: talk on their team's channel, which is where a player
// who connected starts by default, instead of the Public channel spectator voice put them on.
function SpecVoiceTeam()
{
    local VoiceChatRoom Room;
    local PlayerReplicationInfo PRI;

    PRI = PlayerReplicationInfo;
    if (PRI == None || PRI.bOnlySpectator || PRI.Team == None || !SpecVoiceAllowed())
        return;

    Room = GetTeamVoiceRoom(PRI.Team.TeamIndex);
    if (Room == None)
        return;

    Room.AddMember(PRI);
    if (ActiveRoom != Room)
    {
        ActiveRoom = Room;
        PRI.ActiveChannel = Room.ChannelIndex;
        ClientSetActiveRoom(Room.ChannelIndex);
    }
}

// From AutoJoinVoiceChat() below
function ServerSpecVoiceTeam()
{
    SpecVoiceTeam();
}

// Client. In team games a spectator's client first auto-joins when it joins the game (its team
// arrives then), and its Speak(LastActiveChannel) can move it back to Public, or toggle the Team
// room off, after the server's SpecVoiceTeam(). Ask again once it's done; RPCs arrive in order.
simulated function AutoJoinVoiceChat()
{
    Super.AutoJoinVoiceChat();
    if (bSpecVoiceWatched && PlayerReplicationInfo != None && PlayerReplicationInfo.Team != None)
        ServerSpecVoiceTeam();
}

// Client. While spectating, spectator voice keeps us on Public, and ClientGameEnded() saves that
// as the channel to return to. A Join after the match ends (GameEnded) only takes effect next
// map, which would then start on Public; drop it so it starts on the default channel (Team).
function ClientBecameActivePlayer()
{
    Super.ClientBecameActivePlayer();
    if (LastActiveChannel != "" && RepInfo != None && RepInfo.bSpectatorVoiceChat)
    {
        LastActiveChannel = "";
        SaveConfig();
    }
}

exec function ToggleBehindView()
{
    if((ViewTarget.IsA('xPawn') && xPAwn(viewtarget).DrivenVehicle==None) && IsCoaching())
        return;
    ServerToggleBehindview();
}

function ServerToggleBehindView()
{
    local bool B;

    if ( Level.NetMode == NM_Standalone || Level.Game.bAllowBehindView || Vehicle(Pawn) != None || PlayerReplicationInfo.bOnlySpectator || PlayerReplicationInfo.bAdmin || IsA('Admin') || PlayerReplicationInfo.bOutOfLives)
    {
        if ( (Vehicle(Pawn)==None) || (Vehicle(Pawn).bAllowViewChange) )    // Allow vehicles to limit view changes
        {
            B = !bBehindView;
            ClientSetBehindView(B);
            bBehindView = B;
        }
    }
}

state spectating
{
    // SPEC-CAM: on a dedicated server a remote spectator's camera is only used to pick
    // what is relevant to it (ServerTickClients), but stock works it out in full every
    // tick: for a vehicle target that's two extent traces plus a SetLocation, about
    // 3.4 us. With SpectatorCameraInterval set, the last camera is reused for that long,
    // moved by how far the target moved. The view target changing, or being destroyed,
    // still recomputes at once. Off (0), the first test always fails.
    event PlayerCalcView(out actor ViewActor, out vector CameraLocation, out rotator CameraRotation) // SPEC-CAM
    {                                                                                       // SPEC-CAM
        if ( Level.TimeSeconds - LastPlayerCalcView < class'BS_xPlayer'.default.SpectatorCameraInterval // SPEC-CAM
            && CalcViewActor == ViewTarget && CalcViewActor != None && !CalcViewActor.bDeleteMe ) // SPEC-CAM
        {                                                                                   // SPEC-CAM
            ViewActor = CalcViewActor;                                                      // SPEC-CAM
            CameraLocation = CalcViewLocation + (CalcViewActor.Location - CalcViewActorLocation); // SPEC-CAM
            CameraRotation = CalcViewRotation;                                              // SPEC-CAM
            return;                                                                         // SPEC-CAM
        }                                                                                   // SPEC-CAM
        Global.PlayerCalcView(ViewActor, CameraLocation, CameraRotation);                   // SPEC-CAM
    }                                                                                       // SPEC-CAM

    function BeginState()
    {
        if ( Pawn != None )
        {
            SetLocation(Pawn.Location);
            UnPossess();
        }
        bCollideWorld = true;

        // IT was annoying when we were switching to MouseLooking and Spectating state and had zoomed out. Dunno if it'll break something! haha. ha.
        //CameraDist = Default.CameraDist;

        SetTimer(1.0, True);
    }

    exec function Fire(optional float F)
    {
        if ( bFrozen )
        {
            if ((TimerRate <= 0.0) || (TimerRate > 1.0))
                bFrozen = false;
            return;
        }

        if(IsCoachingRed())
            NextRedPlayer();
        else if(IsCoachingBlue())
            NextBluePlayer();
        else
            ServerViewNextPlayer();
    }

    function Timer()
    {
        if(!IsCoaching())
        Super.Timer();
        else if(ViewTarget==Self)
        {
            if(IsCoachingRed() && NextRedPlayer())
                return;
            else if(IsCoachingBlue() && NextBluePlayer())
                return;
        }
        else if(ViewTarget.IsA('xPawn'))
        {
            if(IsCoachingRed()) {
                if(xPawn(ViewTarget).PlayerReplicationInfo != None && xPAwn(ViewTarget).PlayerReplicationInfo.Team.TeamIndex!= 0)
                    NextRedPlayer();
            } else if (IsCoachingBlue()) {
                if(xPawn(ViewTarget).PlayerReplicationInfo != None && xPawn(ViewTarget).PlayerReplicationInfo.Team.TeamIndex!= 1)
                    NextBluePlayer();
            }
        }
    }

    // Return to spectator's own camera.
    exec function AltFire( optional float F )
    {
        if(IsCoaching())
            return;
        else
            Super.AltFire(F);
    }
}

simulated function CallVote(byte b, optional byte p, optional string Options, optional int p2, optional string Options2)
{
    if(!IsValidVote(b,p,Options,options2))
        return;
    if(UTCompPRI==None)
        UTCompPRI=Class'UTComp_Util'.Static.GetUTCompPRI(PlayerReplicationInfo);
    if(PlayerReplicationInfo!=None && UTCompPRI!=None && PlayerReplicationInfo.bAdmin)
        UTCompPRI.PassVote(b,p,Options,GetPlayerName(),p2,Options2);
    if(UTCompPRI!=None)
        UTCompPRI.CallVote(b,p, Options,GetPlayerName(), p2, Options2);
}

simulated function string GetPlayerName()
{
    if(PlayerReplicationInfo!=None)
        return PlayerReplicationInfo.PlayerName;
    return "";
}

function bool IsValidVote(byte b, byte p, out string S, string S2)
{
    local array<String> maplist;
    local int i;
    local bool bServerHasMap;


    if(UTCompPRI==None)
        UTCompPRI=Class'UTComp_Util'.Static.GetUTCompPRI(PlayerReplicationInfo);

    if(PlayerReplicationInfo==None || (PlayerReplicationInfo.bOnlySpectator && !PlayerReplicationInfo.bAdmin))
    {
        ClientMessage("Sorry, only non-spectating players may call votes.");
        return false;
    }
    if(UTCompPRI==None || UTcompPRI.CurrentVoteID!=255)
    {
        ClientMessage("Sorry, a vote is already in progress.");
        return false;
    }
    if(uWarmup==None)
        foreach DynamicActors(class'UTComp_Warmup', uWarmup)
            break;
    if(b>10 || b<0)
    {
        ClientMessage("An Error occured, this is an invalid vote");
        return false;
    }
    if(b==6 || b==7)
    {
        S=CheckShortMapName(S);
        Level.Game.LoadMapList("", MapList);

        for(i=0; i<maplist.length; i++)
        {
            if(maplist[i]~=S)
            {
                bServerHasMap=True;
                break;
            }
        }
        if(!bServerHasMap || Left(S, 4)~="Tut-" || Left(S, 4)~="Mov-")
        {
            ClientMessage("Sorry, this map is not valid");
            return false;
        }
    }
    return true;
}


simulated function NotifyEndWarmup()
{
    NotReady(true);
    // ResetClock, not SetClockTime: this RPC can run on the client before the
    // UTComp_Warmup.bInWarmup=False update arrives (separate channels, no
    // ordering), and SetClockTime's warmup check would then re-post the
    // 4-second "You are in warmup" message as the match starts.
    if(GameReplicationInfo!=None)
        ResetClock(GameReplicationInfo.TimeLimit*60+1);
    // The warmup message is re-posted every second up to the last countdown tick, so
    // it would otherwise stay up for most of its LifeTime into the match. Switch 1
    // removes it (see UTComp_InWarmupMessage).
    ReceiveLocalizedMessage(class'UTComp_InWarmupMessage', 1);
    // Same for the countdown's last number ("1"), which would otherwise stay up for its
    // lifetime after the match starts. Switch 0 removes it (see UTComp_Warmup_CountDown).
    ReceiveLocalizedMessage(class'UTComp_Warmup_CountDown', 0);
    ResetEpicStats();
    ResetUTCompStats();
    // A client that sat through warmup is already initialized, so only use a
    // short post-warmup grace period.  TryStartAutoDemo still enforces all
    // replication/readiness checks before launching the recorder.
    QueueAutoDemoStart(AUTODEMO_POST_WARMUP_DELAY);
    bInTimedOvertime=false;
}

simulated function NotifyRestartMap()
{
    NotReady(true);
    // Cancel a start that was queued on the old map before stopping a demo that
    // UTComp itself actually started.
    bAutoDemoPending = false;
    AutoDemoEarliestStartTime = 0.0;
    if(bAutoDemoStarted)
    {
        ConsoleCommand("StopDemo");
        bAutoDemoStarted=False;
    }
    ScreenShotsTaken=0;
    ResetUTCompStats();
    ResetEpicStats();
    bDisplayWinner=False;
    bDisplayLoser=False;
    if(GameReplicationInfo!=None)
        SetClockTime(GameReplicationInfo.TimeLimit*60+1);
}

simulated function ResetUTCompStats()
{
    local int i;
    local UTComp_PRI uPRI;

    for(i = 0; i < NormalWepStatsPrim.Length; i++)
    {
        NormalWepStatsPrim[i].Damage=0;
        NormalWepStatsPrim[i].Hits=0;
        NormalWepStatsPrim[i].Percent=0;
    }
    for (i = 0; i < NormalWepStatsalt.Length; i++)
    {
        NormalWepStatsalt[i].Damage=0;
        NormalWepStatsalt[i].Hits=0;
        NormalWepStatsalt[i].Percent=0;
    }
    CustomWepStats.Length=0;
    DamG=0;

    if (PlayerReplicationInfo != None)
    {
        uPRI = class'UTComp_Util'.static.GetUTCompPRI(PlayerReplicationInfo);
        uPRI.FlagGrabs = 0;
        uPRI.FlagCaps = 0;
        uPRI.FlagPickups = 0;
        uPRI.FlagKills = 0;
        uPRI.FlagSaves = 0;
        uPRI.FlagDenials = 0;
        uPRI.Assists = 0;
        uPRI.Covers = 0;
        uPRI.CoverSpree = 0;
        uPRI.Seals = 0;
        uPRI.SealSpree = 0;
        uPRI.DefKills = 0;
    }
}

simulated function ResetEpicStats()
{
    local TeamPlayerReplicationInfo tPRI;
    local int i;

    if(PlayerReplicationInfo != None)
    {
        PlayerReplicationInfo.Score = 0;
        PlayerReplicationInfo.Deaths = 0;
        PlayerReplicationInfo.GoalsScored = 0;
        PlayerReplicationInfo.Kills = 0;
        PlayerReplicationInfo.StartTime = 0;
    }

    if (TeamPlayerReplicationInfo(PlayerReplicationInfo) != None)
    {
        tPRI=Teamplayerreplicationinfo(PlayerReplicationInfo);
        tPRI.bFirstBlood=False;
        tPRI.FlagTouches=0;
        tPRI.FlagReturns=0;
        for(i=0; i<=5; i++)
        {
            tPRI.Spree[i]=0;
            tPRI.MultiKills[i]=0;
        }
        tPRI.MultiKills[6]=0;
        tPRI.flakcount=0;
        tPRI.combocount=0;
        tPRI.headcount=0;
        tPRI.ranovercount=0;
        tPRI.DaredevilPoints=0;
        tPRI.Suicides=0;
        for(i=0; i<=4; i++)
            tPRI.Combos[i]=0;
        for ( i = tPRI.VehicleStatsArray.Length - 1; i >= 0; i-- )
        {
            tPRI.VehicleStatsArray.Remove(i,1);
        }
        for ( i = tPRI.WeaponStatsArray.Length - 1; i >= 0; i-- )
        {
            tPRI.WeaponStatsArray.Remove(i,1);
        }
    }
}

simulated function SetClockTime(int iTime)
{
    if(uWarmup!=None && uWarmup.bInWarmup)
    {
        if(PlayerReplicationInfo!=None)
            ReceiveLocalizedMessage(class'UTComp_InWarmupMessage',,,,self);

        // The server sends this once a second during warmup, and GRI.Timer also counts
        // the clock down on its own phase. With the two phases close, network jitter let
        // the local tick and the next call land in either order, so the clock stepped
        // twice in quick succession or paused. Re-phasing GRI.Timer to one second after
        // each call means the local tick only fires when a call is late, and a late call
        // then carries the value already shown. Clients only: a listen host's GRI is the
        // server's.
        if(Level.NetMode==NM_Client && GameReplicationInfo!=None)
        {
            // A call more than a second late arrives after two local ticks and would step
            // the clock back up by one. Keep the lower value, and leave the local tick
            // alone so a genuine +1 (warmup restarting) still gets taken next second.
            if(iTime == GameReplicationInfo.RemainingTime + 1)
                return;
            GameReplicationInfo.SetTimer(Level.TimeDilation, true);
        }
    }

    ResetClock(iTime);
}

// Clock half of SetClockTime, without the warmup message. Not replicated:
// it only ever runs where its caller runs.
simulated function ResetClock(int iTime)
{
    if(GameReplicationInfo!=None)
    {
        GameReplicationInfo.Remainingtime = iTime;
        GameReplicationInfo.RemainingMinute = iTime;
        GameReplicationInfo.Elapsedtime =  0;
    }
    if(PlayerReplicationInfo!=None)
        PlayerReplicationInfo.StartTime = 0;
}

simulated function SetClockTimeOnly(int iTime)
{
    if(GameReplicationInfo!=None)
    {
        GameReplicationInfo.Remainingtime = iTime;
    }
}

simulated function SetEndTimeOnly(int iTime)
{
    OvertimeEndTime=Gamereplicationinfo.ElapsedTime;
    bInTimedOvertime=True;
}

// The scoreboard only refreshes FPHTime while it is drawn, and stops refreshing
// it once bDisplayWinner/bDisplayLoser are set. Without this, the Time and PPH
// columns freeze at whenever the scoreboard was last open before the match ended.
function PlayWinMessage(bool bWinner)
{
    Super.PlayWinMessage(bWinner);

    if(myHUD != None && ScoreBoardDeathMatch(myHUD.ScoreBoard) != None && GameReplicationInfo != None)
        ScoreBoardDeathMatch(myHUD.ScoreBoard).FPHTime = GameReplicationInfo.ElapsedTime;
}

exec function AdminReady()
{
    ServerAdminReady();
}

function BroadcastVote(bool b)
{
    if(b)
        Level.Game.Broadcast(self, PlayerReplicationInfo.PlayerName@"voted yes.");
    else
        Level.Game.Broadcast(self, PlayerReplicationInfo.PlayerName@"voted no.");
}

function BroadcastReady(bool b)
{
    if(b)
        Level.Game.Broadcast(self, PlayerReplicationInfo.PlayerName@"is now ready.");
    else
        Level.Game.Broadcast(self, PlayerReplicationInfo.PlayerName@"is no longer ready.");
}

function ServerAdminReady()
{
    if(PlayerReplicationInfo!=None && PlayerReplicationInfo.bAdmin)
    {
        if(uWarmup==None)
            foreach DynamicActors(class'UTComp_Warmup', uWarmup)
                break;
        if(uWarmup!=None)
            uWarmup.bAdminBypassReady=True;
    }
}

exec function SetName(coerce string S)
{
    S=StripColorCodes(S);
    Super.SetName(S);
    ReplaceText(S, " ", "_");
    ReplaceText(S, "\"", "");
    SetColoredNameOldStyle(Left(S, 20));
    Settings.CurrentSelectedColoredName=255;
    SaveSettings();staticsaveconfig();
}

exec function SetNameNoReset(coerce string S)
{
    S=StripColorCodes(S);
    Super.SetName(S);
    ReplaceText(S, " ", "_");
    ReplaceText(S, "\"", "");
    SetColoredNameOldStyle(S);
}

simulated function SetColoredNameOldStyle(optional string S2, optional bool bShouldSave)
{
    local string S;
    local byte k;
    local byte numdoatonce;
    local byte m;

    if(Level.NetMode==NM_DedicatedServer || PlayerReplicationInfo==None)
        return;

    if (S2=="")
    {
       S2=PlayerReplicationInfo.PlayerName;
    }
    for(k=1; k<=Len(S2); k++)
    {
        numdoatonce=1;
        for(m=k;m<Len(S2)&& Settings.ColorName[k-1] == Settings.ColorName[m] ;m++)
        {
            numdoatonce++;
            k++;
        }
        S=S$class'UTComp_Util'.Static.MakeColorCode(Settings.ColorName[k-1])$Right(Left(S2, k), numdoatonce);
    }
    if (UTCompPRI!=None)
        UTCompPRI.SetColoredName(S);
}

simulated function string FindColoredName(int CustomColors)
{
    local string S;
    local string S2;
    local int i;

    if(Level.NetMode==NM_DedicatedServer || PlayerReplicationInfo==None)
    return "";

    if(S2=="")
    {
       S2=Settings.ColoredName[CustomColors].SavedName;
    }

    for(i=0; i<Len(S2); i++)
        S $= class'UTComp_Util'.Static.MakeColorCode(Settings.ColoredName[CustomColors].SavedColor[i])$Mid(Settings.ColoredName[CustomColors].SavedName,i,1);
    return S;
}

simulated function string AddNewColoredName(int CustomColors)
{
    local string S;
    local byte k;
    local byte numdoatonce;
    local byte m;
    local string S2;

    if(Level.NetMode==NM_DedicatedServer || PlayerReplicationInfo==None)
        return "";

    if(S2=="")
    {
       S2=Settings.ColoredName[CustomColors].SavedName;
    }
    SetNameNoReset(S2);
    for(k=0; k<20; k++)
        Settings.ColorName[k]=Settings.ColoredName[CustomColors].SavedColor[k];
    for(k=1; k<=Len(S2); k++)
    {
        numdoatonce=1;
        for(m=k;m<Len(S2)&& Settings.ColoredName[CustomColors].SavedColor[k-1] == Settings.ColoredName[CustomColors].SavedColor[m] ;m++)
        {
            numdoatonce++;
            k++;
        }
        S=S$class'UTComp_Util'.Static.MakeColorCode(Settings.ColoredName[CustomColors].SavedColor[k-1])$Right(Left(S2, k), numdoatonce);
    }
    return S;
}

simulated function SaveNewColoredName()
{
    local int n;
    local int l;

    n=Settings.ColoredName.Length+1;
    Settings.ColoredName.Length=n;

    Settings.ColoredName[n-1].SavedName=PlayerReplicationInfo.PlayerName;

    for(l=0; l<20; l++)
        Settings.ColoredName[n-1].SavedColor[l]=Settings.ColorName[l];

}

exec function ShowColoredNames()
{
    local int i, j;
    local string S;
    for(i=0; i<Settings.ColoredName.Length; i++)
    {
        Log(Settings.ColoredName[i].SavedName);
        for(j=0; j<20; j++)
            S=S$Settings.ColoredName[i].SavedColor[j].R@Settings.ColoredName[i].SavedColor[j].G@Settings.ColoredName[i].SavedColor[j].B;
        Log(S);
    }
}


simulated function SetColoredNameOldStyleCustom(optional string S2, optional int CustomColors)
{
    local string S;
    local byte k;
    local byte numdoatonce;
    local byte m;

    if(Level.NetMode==NM_DedicatedServer || PlayerReplicationInfo==None)
        return;

    if(S2=="")
    {
       S2=Settings.ColoredName[CustomColors].SavedName;
    }
    SetNameNoReset(S2);

    for(k=0; k<20; k++)
        Settings.ColorName[k]=Settings.ColoredName[CustomColors].SavedColor[k];
    SaveSettings();
    for(k=1; k<=Len(S2); k++)
    {
        numdoatonce=1;
        for(m=k;m<Len(S2)&& Settings.ColoredName[CustomColors].SavedColor[k-1] == Settings.ColoredName[CustomColors].SavedColor[m] ;m++)
        {
            numdoatonce++;
            k++;
        }
        S=S$class'UTComp_Util'.Static.MakeColorCode(Settings.ColoredName[CustomColors].SavedColor[k-1])$Right(Left(S2, k), numdoatonce);
    }
    if(UTCompPRI!=None)
        UTCompPRI.SetColoredName(S);
}

exec function ListColoredNames()
{
    local int i;
    for(i=0; i<Settings.ColoredName.Length; i++)
        echo(Settings.coloredname[i].SavedName);
}

simulated function SetShowSelf(Bool b)
{
    Settings.bShowSelfInTeamOverlay=b;
    SaveSettings();staticsaveconfig();
    if(UTCompPRI!=None)
        UTCompPRI.SetShowSelf(b);
}

simulated function SetOverlayEnabled(Bool b)
{
    Settings.bOverlayEnabled=b;
    SaveSettings();
    staticsaveconfig();
    if(Overlay!=None)
        Overlay.OverlayEnabled=b;
}

simulated function SetPowerupOverlayEnabled(Bool b)
{
    Settings.bPowerupOverlayEnabled=b;
    SaveSettings();
    staticsaveconfig();
}

simulated function SetOverlayDrawIcons(Bool b)
{
    Settings.bOverlayDrawIcons=b;
    SaveSettings();
    staticsaveconfig();
}

simulated function string StripColorCodes(String S)
{
    local array<string> StringParts;
    local int i;
    local string S2;

    Split(S, chr(27), stringParts);
    if(StringParts.Length>=1)
        S2=StringParts[0];
    for(i=1; i<stringParts.Length; i++)
    {
        StringParts[i]=Right(StringParts[i], Len(stringParts[i])-3);
        S2=S2$stringParts[i];
    }
    if(Right(s2,1)==chr(27))
        S2=Left(S2, Len(S2)-1);
    return S2;
}

simulated function reskinall()
{
    local UTComp_xPawn P;
    if(Level.NetMode==NM_DedicatedServer)
        return;
    // ColorSkins keeps invisible players invisible. Corpses keep their dark skin or DeRes
    // materials.
    foreach dynamicactors(class'UTComp_xPawn', P)
    {
        if(!P.bPlayedDeath)
            P.ColorSkins();
    }
}

function bool AllowTextMessage(string Msg)
{
    local int k;

    if ( (Level.NetMode == NM_Standalone) || PlayerReplicationInfo.bAdmin )
        return true;

    if ( (Level.Pauser == none) && (Level.TimeSeconds - LastBroadcastTime < 0.66) )
        return false;

    // lower frequency if same text
    if ( Level.TimeSeconds - LastBroadcastTime < 5 )
    {
        Msg = Left(Msg,Clamp(len(Msg) - 4, 8, 64));
        for ( k=0; k<4; k++ )
            if ( LastBroadcastString[k] ~= Msg )
                return false;
    }
    for ( k=3; k>0; k-- )
        LastBroadcastString[k] = LastBroadcastString[k-1];

    LastBroadcastTime = Level.TimeSeconds;
    return true;
}

simulated function ClientCallMapVote(String S, int i)
{
    CallVote(6,,CheckShortMapName(S));
}

simulated function string CheckShortMapName(coerce string MapName)
{
    if(mapname~= "Joust")
        mapName="CTF-1on1-Joust";
    else if(mapname~= "Avaris")
        mapName="CTF-Avaris";
    else if(mapname~= "Bol" || mapname~= "Bolwerk" || mapname~= "Boll" || mapname~= "Bollwerk")
        mapName="CTF-BollwerkRuins2004-PRO";
    else if(mapname~= "Bridge")
        mapName="CTF-BridgeOfFate";
    else if(mapname~= "Chrome")
        mapName="CTF-Chrome";
    else if(mapname~= "Cit" || mapname~= "Citadel")
        mapName="CTF-Citadel";
    else if(mapname~= "Dec" || mapname~= "December")
        mapName="CTF-December";
    else if(mapname~= "Face" || mapname~= "FaceClassic")
        mapName="CTF-FaceClassic";
    else if(mapname~= "Geo")
        mapName="CTF-GeoThermal";
    else if(mapname~= "Grendel")
        mapName="DM-DE-GrendelKeep";
    else if(mapname~= "Face3")
        mapname="CTF-Face3";
    else if(mapname~= "Geo")
        mapname="CTF-GeoThermal";
    else if(mapname~= "Jan" || mapname ~="January")
        mapname="CTF-January";
    else if(mapname~= "Lost" || mapname ~="LostFaith")
        mapname="CTF-LostFaith";
    else if(mapname~= "Magma")
        mapname="CTF-Magma";
    else if(mapname~= "Maul")
        mapname="CTF-Maul";
    else if(mapname~="Orb" || mapname~="Orbital" || mapname~="Orbital2")
        mapname="CTF-Orbital2";
    else if(mapname~="smote")
        mapname="CTF-Smote";
    else if(mapname~="TwinTombs")
        mapname="CTF-TwinTombs";
    else if(mapname~="Iron" || mapname~="IronDust")
        mapname="DM-1on1-IronDust";
    else if(mapname~="roughinery" || mapname~="Rough")
        mapname="DM-1on1-Roughinery";
    else if(mapname~="roughFPS" || mapname~="Rough-FPS")
        mapname="DM-1on1-Roughinery-FPS";
    else if(mapname~="Lea")
        mapname="DM-1on1-Lea";
    else if(mapname~="DeckFPS" || mapname~="Deck--FPS")
        mapname="DM-1on1-Roughinery-FPS";
    else if(mapname~="camp" || mapname~="campgrounds" || mapname~="dm6")
        mapname="DM-Campgrounds2004-G1E";
    else if(mapname~="Spirit")
        mapname="DM-1on1-Spirit";
    else if(mapname~="Squader")
        mapname="DM-1on1-Squader";
    else if(mapname~="Trite")
        mapname="DM-1on1-Trite";
    else if(mapname~="Ant" || mapname~="Antalus")
        mapname="DM-Antalus";
    else if(mapname~="Asb" || mapname~="Asbestos")
        mapname="DM-Asbestos";
    else if(mapname~="comp" || mapname~="Compressed")
        mapname="DM-Compressed";
    else if(mapname~="corr" || mapname~="Corrugation")
        mapname="DM-Corrugation";
    else if(mapname~="curse" || mapname~="curse4")
        mapname="DM-Curse4";
    else if(mapname~="Deck" || mapname~="Deck17")
        mapname="DM-Deck17";
    //begin dnx3 code
    else if(mapname~= "Torlan")
        mapName="ONS-Torlan";
    else if(mapname~= "Sev" || mapname~= "Severance")
        mapName="ONS-Severance";
    else if(mapname~= "Red" || mapname~= "Redplanet")
        mapName="ONS-Redplanet";
    else if(mapname~= "Prime" || mapname~= "Prim" || mapname~= "Primeval")
        mapName="ONS-Primeval";
    else if(mapname~= "Frost" || mapname~= "Frostbite")
        mapName="ONS-Frostbite";
    else if(mapname~= "Dria")
        mapName="ONS-Dria";
    else if(mapname~= "Dawn")
        mapName="ONS-Dawn";
    else if(mapname~= "Cross" || mapname~= "Crossfire")
        mapName="ONS-Crossfire";
    else if(mapname~= "Arc" || mapname~= "Arctic" || mapname~= "Arcticstronghold")
        mapName="ONS-Arcticstronghold";
    else if(mapname~= "RRajigar" || mapname~= "rra")
        mapName="DM-RRajigar";
    else if(mapname~= "Rankin" || mapname~= "Rank" || mapname~= "Ran")
        mapName="DM-Rankin";
    else if(mapname~= "Morph" || mapname~= "Morpheus" || mapname~= "Morpheus3")
        mapName="DM-Morpheus3";
    else if(mapname~= "IronDeity")
        mapName="DM-Irondeity";
    else if(mapname~= "Ins" || mapname~= "Insidious")
        mapName="DM-Insidious";
    else if(mapname~= "Gol" || mapname~= "Goliath")
        mapName="DM-Goliath";
    else if(mapname~= "Gael")
        mapName="DM-Gael";
    else if(mapname~= "Flux" || mapname~= "Flux2")
        mapName="DM-Flux2";
    else if(mapname~= "Desert" || mapname~= "Desertisle")
        mapName="DM-Desertisle";
    else if(mapname~= "Osi" || mapname~= "Osiris" || mapname~= "Osiris2")
        mapName="DM-DE-Osiris2";
    else if(mapname~= "Ironic" || mapname~= "Leet" || mapname~= "BestMap")
        mapName="DM-DE-Ironic";
    else if(mapname~= "Grendel" || mapname~= "Gren" || mapname~= "Grendelkeep" || mapname~= "Lame")
        mapName="DM-DE-Grendelkeep";
    else if(mapname~= "Achilles" || mapname~= "Ach" || mapname~= "Achil")
        mapName="DM-CBP2-Achilles";
    else if(mapname~= "Archipel" || mapname~= "Archipelago")
        mapName="DM-CBP2-Archipelago";
    else if(mapname~= "Azures")
        mapName="DM-CBP2-Azures";
    else if(mapname~= "Buli" || mapname~= "Buliwyf")
        mapName="DM-CBP2-Buliwyf";
    else if(mapname~= "Drak" || mapname~= "Drakonis")
        mapName="DM-CBP2-Drakonis";
    else if(mapname~= "Griff" || mapname~= "Griffin")
        mapName="DM-CBP2-Griffin";
    else if(mapname~= "Kadath")
        mapName="DM-CBP2-Kadath";
    else if(mapname~= "Kero" || mapname~= "Kerosene")
        mapName="DM-CBP2-Kerosene";
    else if(mapname~= "Khrono")
        mapName="DM-CBP2-Khrono";
    else if(mapname~= "KillBB" || mapname~= "KillbillyBarn")
        mapName="DM-CBP2-KillbillyBarn";
    else if(mapname~= "Koma")
        mapName="DM-CBP2-Koma";
    else if(mapname~= "Krouj" || mapname~= "KroujKran")
        mapName="DM-CBP2-KroujKran";
    else if(mapname~= "Masu" || mapname~= "Masurao")
        mapName="DM-CBP2-Masurao";
    else if(mapname~= "Meitak")
        mapName="DM-CBP2-Meitak";
    else if(mapname~= "Nifl" || mapname~= "Niflheim")
        mapName="DM-CBP2-Niflheim";
    else if(mapname~= "Recon" || mapname~= "Reconstruct")
        mapName="DM-CBP2-Reconstruct";
    else if(mapname~= "Summit")
        mapName="DM-CBP2-Summit";
    else if(mapname~= "TelMeco" || mapname~= "TelMecoMex")
        mapName="DM-CBP2-TelMecoMEX";
    else if(mapname~= "Temp" || mapname~= "Tempest")
        mapName="DM-CBP2-Tempest";
    else if(mapname~= "Tensile" || mapname~= "TensileSteel")
        mapName="DM-CBP2-TensileSteel";
    else if(mapname~= "Tork" || mapname~= "Torken" || mapname~= "Torkenstein")
        mapName="DM-CBP2-Torkenstein";
    else if(mapname~= "Tydal")
        mapName="DM-CBP2-Tydal";
    else if(mapname~= "Bah" || mapname~= "Bahe" || mapname~= "Bahera")
        mapName="CTF-CBP2-Bahera";
    else if(mapname~= "Botanic")
        mapName="CTF-CBP2-Botanic";
    else if(mapname~= "Deca" || mapname~= "Decadence")
        mapName="CTF-CBP2-Decadence";
    else if(mapname~= "Deep")
        mapName="CTF-CBP2-Deep";
    else if(mapname~= "Gaz" || mapname~= "Gazpacho")
        mapName="CTF-CBP2-Gazpacho";
    else if(mapname~= "Pist" || mapname~= "Pistola")
        mapName="CTF-CBP2-Pistola";
    else if(mapname~= "Sko" || mapname~= "Skorb" || mapname~= "Skorbut")
        mapName="CTF-CBP2-Skorbut";
    else if(mapname~= "Argento")
        mapName="ONS-CBP2-Argento";
    else if(mapname~= "Brass" || mapname~= "Brassed")
        mapName="ONS-CBP2-Brassed";
    else if(mapname~= "Mirage")
        mapName="ONS-CBP2-Mirage";
    else if(mapname~= "Pasar" || mapname~= "Pasargadae")
        mapName="ONS-CBP2-Pasargadae";
    else if(mapname~= "Trop" || mapname~= "Tropica")
        mapName="ONS-CBP2-Tropica";
    else if(mapname~= "Val" || mapname~= "Valarna")
        mapName="ONS-CBP2-Valarna";
    else if(mapname~= "Yorda")
        mapName="ONS-CBP2-Yorda";
    else if(mapname~= "Icarus")
        mapName="ONS-Icarus";
    else if(mapname~= "Ari" || mapname~= "Aridoom")
        mapName="ONS-Aridoom";
    else if(mapname~= "Asc" || mapname~= "Ascend" || mapname~= "Ascendancy")
        mapName="ONS-Ascendancy";
    else if(mapname~= "Goose" || mapname~= "Goose2k4")
        mapName="DM-Goose2k4";
    return MapName;
}

event TeamMessage( PlayerReplicationInfo PRI, coerce string S, name Type  )
{
    local string c;
    local int k;
    // Wait for player to be up to date with replication when joining a server, before stacking up messages
    if ( Level.NetMode == NM_DedicatedServer || GameReplicationInfo == None )
        return;

    if( AllowTextToSpeech(PRI, Type) )
        TextToSpeech( S, TextToSpeechVoiceVolume );
    if ( Type == 'TeamSayQuiet' )
        Type = 'TeamSay';

    //replace the color codes (most lines have none, so skip the 8 Repl passes then)
    if(InStr(S, "^") != -1)
    {
        if(Settings.bAllowColoredMessages)
        {
            for(k=7; k>=0; k--)
            {
                S=Repl(S, "^"$k, ColorReplace(k));
            }
        }
        else
        {
            for(k=7; k>=0; k--)
            {
                S=Repl(S, "^"$k, "");
            }
        }
    }
    // 4chan-style greentext (#789922): only when the message starts with '>'
    if(Asc(S) == 62 && Settings.bAllowColoredMessages)
        S = Chr(27)$Chr(120)$Chr(153)$Chr(34)$S;
    if ( myHUD != None )
    {
        if (Settings.bEnableColoredNamesInTalk)
            Message( PRI, c$S, Type );
        else
            myHud.Message( PRI, c$S, Type );
    }
    if ( (Player != None) && (Player.Console != None) )
    {
        if ( PRI!=None )
        {
            if ( PRI.Team!=None && GameReplicationInfo.bTeamGame)
            {
                if (PRI.Team.TeamIndex==0)
                    c = chr(27)$chr(200)$chr(1)$chr(1);
                else if (PRI.Team.TeamIndex==1)
                    c = chr(27)$chr(125)$chr(200)$chr(253);
            }
            S = PRI.PlayerName$": "$S;
        }
        Player.Console.Chat( c$s, 6.0, PRI );
    }
}

function ServerSay( string Msg )
{
    local controller C;

    // center print admin messages which start with #
    if (PlayerReplicationInfo.bAdmin && left(Msg,1) == "#" )
    {
        Msg = right(Msg,len(Msg)-1);
        for( C=Level.ControllerList; C!=None; C=C.nextController )
            if( C.IsA('PlayerController') )
            {
                PlayerController(C).ClearProgressMessages();
                PlayerController(C).SetProgressTime(6);
                PlayerController(C).SetProgressMessage(0, Msg, class'Canvas'.Static.MakeColor(255,255,255));
            }
        return;
    }
    if(PlayerReplicationInfo.bOnlySpectator && IsCoaching() && gamereplicationinfo.bTeamGame)
        Level.Game.BroadcastTeam( self, Level.Game.ParseMessageString( Level.Game.BaseMutator , self, Msg ) , 'TeamSay');
    else
        Level.Game.Broadcast(self, Msg, 'Say');
}

function ServerTeamSay( string Msg )
{
    LastActiveTime = Level.TimeSeconds;

    if( !GameReplicationInfo.bTeamGame)
    {
        if(!playerreplicationInfo.bOnlySpectator)
        {
            Say( Msg );
            return;
        }
        else
        {
            SpecDMSay(msg);
            return;
        }
    }

    Level.Game.BroadcastTeam( self, Level.Game.ParseMessageString( Level.Game.BaseMutator , self, Msg ) , 'TeamSay');
}

function SpecDMSay(string msg)
{
    local playercontroller P;
    local controller C;

    for(C=Level.ControllerList; C!=None; C=C.NextController)
    {
        P=PlayerController(C);
        if(P!=None && P.PlayerReplicationInfo!=None && P.PlayerReplicationInfo.bOnlySpectator)
            Level.Game.BroadcastHandler.BroadcastText(PlayerReplicationInfo, P, msg, 'teamsay');
    }
}



simulated function Message( PlayerReplicationInfo PRI, coerce string Msg, name MsgType )
{
    local Class<LocalMessage> LocalMessageClass2;

    switch( MsgType )
    {
        case 'Say':
            if ( PRI == None )
                return;

            if(class'UTComp_Util'.Static.GetUTCompPRI(PRI)==None || class'UTComp_Util'.Static.GetUTCompPRI(PRI).ColoredName=="")
                Msg = PRI.PlayerName$": "$Msg;
            else if(pri.team!= none && PRI.Team.TeamIndex == 0)
                Msg= class'UTComp_Util'.Static.GetUTCompPRI(PRI).ColoredName$class'UTComp_Util'.Static.MakeColorCode(RedMessageColor)$": "$Msg;
            else if(pri.team!= none && PRI.Team.TeamIndex == 1)
                Msg= class'UTComp_Util'.Static.GetUTCompPRI(PRI).ColoredName$class'UTComp_Util'.Static.MakeColorCode(blueMessageColor)$": "$Msg;
            else
                MSG= class'UTComp_Util'.Static.GetUTCompPRI(PRI).ColoredName$class'UTComp_Util'.Static.MakeColorCode(yellowMessageColor)$": "$Msg;
            LocalMessageClass2 = class'SayMessagePlus';
            break;

        case 'TeamSay':
            if ( PRI == None )
                return;
            if(class'UTComp_Util'.Static.GetUTCompPRI(PRI)==None || class'UTComp_Util'.Static.GetUTCompPRI(PRI).ColoredName=="")
                Msg = PRI.PlayerName$"("$PRI.GetLocationName()$"): "$Msg;
            else
                Msg = class'UTComp_Util'.Static.GetUTCompPRI(PRI).ColoredName$class'UTComp_Util'.Static.MakeColorCode(GreenMessageColor)$"("$PRI.GetLocationName()$"): "$Msg;
            LocalMessageClass2 = class'TeamSayMessagePlus';
            break;

        case 'CriticalEvent':
            LocalMessageClass2 = class'CriticalEventPlus';
            myHud.LocalizedMessage( LocalMessageClass2, 0, None, None, None, Msg );
            return;

        case 'DeathMessage':
            LocalMessageClass2 = class'xDeathMessage';
            break;

        default:
            LocalMessageClass2 = class'StringMessagePlus';
            break;
    }
    if(myHud!=None)
        myHud.AddTextMessage(Msg,LocalMessageClass2,PRI);
}

function GetMapList()
{
    UTCompPRI.GetMapList();
}

function string randomcolor()
{
    local color thecolor;
    theColor.R=Rand(250);
    theColor.G=Rand(250);
    theColor.B=Rand(250);
    return class'UTComp_Util'.Static.MakeColorCode(thecolor);
}

function string ColorReplace(int k)   //makes the 8 primary colors
{
    local color theColor;

    theColor.R=GetBit(k,0)*250;
    theColor.G=GetBit(k,1)*250;
    theColor.B=GetBit(k,2)*250;  //cant be 255 because of the chat window
    return class'UTComp_Util'.Static.MakeColorCode(theColor);
}

simulated function int GetBit(int theInt, int bitNum)
{
    return ((theInt & 1<<bitNum));
}

simulated function bool GetBitBool(int theInt, int bitNum)
{
   return ((theInt & 1<<bitNum)!=0);
}

simulated function MatchHudColor()
{
    local HudCDeathMatch DMHud;
    if(myHud==None || HudCDeathMatch(myHud)==None)
        return;
    DMHud=HudCDeathMatch(myHud);
    if(!HUDSettings.bMatchHudColor)
    {
        DMHud.HudColorRed=class'HudCDeathMatch'.default.HudColorRed;
        DMHud.HudColorBlue=class'HudCDeathMatch'.default.HudColorBlue;
        return;
    }

    if(!Settings.bEnemyBasedSkins)
    {
        if(Settings.ClientSkinModeRedTeammate == 3)
        {
            DMHud.HudColorRed=Settings.RedTeammateUTCompSkinColor;
        }
        else if(Settings.ClientSkinModeRedTeammate == 2
            || Settings.ClientSkinModeRedTeammate == 1)
        {
            DMHud.HudColorRed=class'UTComp_xPawn'.default.BrightSkinColors[Settings.PreferredSkinColorRedTeammate];
        }

        if(Settings.ClientSkinModeBlueEnemy == 3)
        {
            DMHud.HudColorBlue=Settings.BlueEnemyUTCompSkinColor;
        }
        else if(Settings.ClientSkinModeBlueEnemy == 2
            || Settings.ClientSkinModeBlueEnemy == 1)
        {
            DMHud.HudColorBlue=class'UTComp_xPawn'.default.BrightSkinColors[Settings.PreferredSkinColorBlueEnemy];
        }
    }
    else
    {
        if(Settings.ClientSkinModeRedTeammate == 3)
        {
            DMHud.HudColorBlue=Settings.RedTeammateUTCompSkinColor;
            DMHud.HudColorRed=Settings.RedTeammateUTCompSkinColor;
        }
        else if(Settings.ClientSkinModeRedTeammate == 2
            || Settings.ClientSkinModeRedTeammate == 1)
        {
            DMHud.HudColorBlue=class'UTComp_xPawn'.default.BrightSkinColors[Settings.PreferredSkinColorRedTeammate];
            DMHud.HudColorRed=class'UTComp_xPawn'.default.BrightSkinColors[Settings.PreferredSkinColorRedTeammate];
        }
    }
}

function BecomeSpectator()
{
    local bool bOverridden;

    bOverridden = BeginPreMatchJoinOverride();
    super.BecomeSpectator();
    if (bOverridden)
        EndPreMatchJoinOverride();
    ResetUTCompStats();
    ResetNet();
}

function ResetNet()
{
    if(UTCompPRI!=None)
        UTCompPRI.RealKills=0;
}

// bDodgedThisFall is a per-fall latch normally cleared by PlayerWalking.NotifyLanded. If a
// fall ever ends without that reset (e.g. landing handled in another state), a stale true
// would make the next landing wrongly count as a dodge. Clear it whenever a fresh pawn is
// (re)possessed so it can never survive across a respawn - on the server (Possess) and on
// the owning client (ClientRestart).
function Possess(Pawn aPawn)
{
    bDodgedThisFall = false;
    super.Possess(aPawn);
}

function ClientRestart(Pawn NewPawn)
{
    bDodgedThisFall = false;
    // Force MaybeSendCamOffsetToServer to re-push our 3p offset: the server's new pawn
    // starts at the default offset, but the dedup cache below persists on this controller
    // across deaths, so without clearing it we'd never re-send and server 3p aim would be
    // wrong until the next slider change.
    LastSentCamOffset = vect(0,0,0);
    LastSentCamDist = -1;
    super.ClientRestart(NewPawn);
    // Pawn, not NewPawn: super drops a torn-off pawn. If the pawn hasn't replicated yet,
    // WaitingForPawn calls this again once it has.
    if (VehicleSnap != None)
        VehicleSnap.PawnChanged(Pawn);
}

// SPEC-CAM: a dead player watches its own body (or whoever the game shows) exactly like
// a spectator, so the server reuses its camera the same way; see spectating.PlayerCalcView.
state Dead                                                                                  // SPEC-CAM
{                                                                                           // SPEC-CAM
    event PlayerCalcView(out actor ViewActor, out vector CameraLocation, out rotator CameraRotation) // SPEC-CAM
    {                                                                                       // SPEC-CAM
        if ( Level.TimeSeconds - LastPlayerCalcView < class'BS_xPlayer'.default.SpectatorCameraInterval // SPEC-CAM
            && CalcViewActor == ViewTarget && CalcViewActor != None && !CalcViewActor.bDeleteMe ) // SPEC-CAM
        {                                                                                   // SPEC-CAM
            ViewActor = CalcViewActor;                                                      // SPEC-CAM
            CameraLocation = CalcViewLocation + (CalcViewActor.Location - CalcViewActorLocation); // SPEC-CAM
            CameraRotation = CalcViewRotation;                                              // SPEC-CAM
            return;                                                                         // SPEC-CAM
        }                                                                                   // SPEC-CAM
        Global.PlayerCalcView(ViewActor, CameraLocation, CameraRotation);                   // SPEC-CAM
    }                                                                                       // SPEC-CAM
}                                                                                           // SPEC-CAM

state PlayerWalking
{
    // Stock PlayerController.PlayerCalcView for the first-person view of our own pawn,
    // written out in place: the same-tick cache, then CalcFirstPersonView and CacheCalcView,
    // in stock order. The server calls this for every client every tick (relevancy), and
    // stock spends four script calls on it. UTComp_xPawn.SpecialCalcView returns false
    // in first person without side effects, so it is skipped for it; any other special
    // pawn, behind view, ambient shake and the ViewTarget repair go to stock.
    // A zero ShakeOffset adds only zeros in stock, so the axes are skipped then.
    event PlayerCalcView(out actor ViewActor, out vector CameraLocation, out rotator CameraRotation)
    {
        local vector X, Y, Z;

        if ( LastPlayerCalcView == Level.TimeSeconds && CalcViewActor != None && CalcViewActor.Location == CalcViewActorLocation )
        {
            ViewActor = CalcViewActor;
            CameraLocation = CalcViewLocation;
            CameraRotation = CalcViewRotation;
            return;
        }

        if ( bBehindView || Pawn == None || ViewTarget != Pawn || Pawn.bDeleteMe || bEnableAmbientShake
            || (Pawn.bSpecialCalcView && UTComp_xPawn(Pawn) == None) )
        {
            Global.PlayerCalcView(ViewActor, CameraLocation, CameraRotation);
            return;
        }

        ViewActor = Pawn;
        CameraRotation = Normalize(Rotation + ShakeRot);
        CameraLocation = Pawn.Location + Pawn.EyePosition() + Pawn.WalkBob;
        if (ShakeOffset != vect(0,0,0))
        {
            GetAxes(Rotation, X, Y, Z);
            CameraLocation = CameraLocation + ShakeOffset.X * X + ShakeOffset.Y * Y + ShakeOffset.Z * Z;
        }

        CalcViewActor = ViewActor;
        CalcViewActorLocation = ViewActor.Location;
        CalcViewLocation = CameraLocation;
        CalcViewRotation = CameraRotation;
        LastPlayerCalcView = Level.TimeSeconds;
    }

    // Multi-dodge bookkeeping, in the one place both sides of the connection execute.
    //
    // This used to sit in PlayerTick, and that is why dodge landings stuttered online.
    // PlayerTick is never called on a dedicated server for a remote player: in
    // APlayerController::Tick a remote player's controller has RemoteRole ==
    // ROLE_AutonomousProxy and no local Player, so it takes the first branch -- kick-idler
    // checks, ProcessState, UpdateTimers, SendClientAdjustment -- and eventPlayerTick is
    // only reached in the else branch, which needs a local viewport (UnLevTic.cpp:667-742).
    // So bDodgedThisFall was latched on the client and never on the server, the counter was
    // decremented on the client and never on the server, and the two sides went into
    // NotifyLanded asking different questions. The client kept its momentum (x0.8) while the
    // server killed it (x0.1), or the reverse, and the server's ClientAdjustPosition snapped
    // the difference back. Whether it bit depended on whether the server's DoubleClickDir
    // still happened to be DCLICK_Active when it processed the landing -- which is a
    // question about move batching and packet loss, hence intermittent.
    //
    // ProcessMove is the right home because it is the shared path: the client reaches it
    // through ReplicateMove (and again through MoveAutonomous when replaying saved moves
    // after a correction), the server through ServerMove -> MoveAutonomous. It is also where
    // stock puts the same decision -- UnrealPlayer.PlayerWalking.ProcessMove is the only
    // place DoubleClickDir becomes DCLICK_Active, and stock NotifyLanded reads it straight
    // back. Setting and reading in the same path is what keeps the two sides agreeing.
    //
    // The stock part runs first because it is what performs the dodge and sets DCLICK_Active.
    //
    // The stock part is the two Super levels written out in place, saving two script calls
    // per move on server and client: UnrealPlayer.PlayerWalking.ProcessMove, then
    // PlayerController.PlayerWalking.ProcessMove, in their exact order. Differences that
    // give the same result: unused locals dropped, and Pawn.ShouldCrouch() and
    // Pawn.SetViewPitch() only called when they would change a value (they do nothing
    // else; the only ShouldCrouch overrides, on warheads, are empty).
    function ProcessMove(float DeltaTime, vector NewAccel, eDoubleClickDir DoubleClickMove, rotator DeltaRot)
    {
        local UTComp_xPawn MDPawn;

        // UnrealPlayer.PlayerWalking.ProcessMove
        if ( (DoubleClickMove == DCLICK_Active) && (Pawn.Physics == PHYS_Falling) )
            DoubleClickDir = DCLICK_Active;
        else if ( (DoubleClickMove != DCLICK_None) && (DoubleClickMove < DCLICK_Active) )
        {
            if ( UnrealPawn(Pawn).Dodge(DoubleClickMove) )
                DoubleClickDir = DCLICK_Active;
        }

        // PlayerController.PlayerWalking.ProcessMove
        if ( Pawn == None )
            return;
        if ( Pawn.Acceleration != NewAccel )
            Pawn.Acceleration = NewAccel;
        if ( bDoubleJump && (bUpdating || Pawn.CanDoubleJump()) )
            Pawn.DoDoubleJump(bUpdating);
        else if ( bPressedJump )
            Pawn.DoJump(bUpdating);

        // Native SetViewPitch only stores (Pitch & 65535) >> 8 in the const byte ViewPitch
        // (UnPawn.cpp:139), but as a non-final native each call is a name lookup plus
        // CallFunction. The pitch leaves its 256-unit step far less often than this runs,
        // so it's only called when the stored value would change (nothing overrides it).
        if ( Pawn.ViewPitch != ((Rotation.Pitch & 65535) >> 8) )
            Pawn.SetViewPitch(Rotation.Pitch);

        if ( Pawn.Physics != PHYS_Falling )
        {
            if (bDuck == 0)
            {
                if ( Pawn.bWantsToCrouch )
                    Pawn.ShouldCrouch(false);
            }
            else if ( Pawn.bCanCrouch && !Pawn.bWantsToCrouch )
                Pawn.ShouldCrouch(true);
        }

        if (DoubleClickDir != DCLICK_Active)
            return;
        MDPawn = UTComp_xPawn(Pawn);
        if (MDPawn == None)
            return;

        // Latched rather than read live, because the consume below clears DoubleClickDir
        // and the landing can come many moves later. NotifyLanded reads and resets it.
        bDodgedThisFall = true;

        // Consume a multi-dodge and free DoubleClickDir for the next one, but only while
        // the counter allows it -- this is what gates permission to chain dodges. The
        // counter is refilled in UTComp_xPawn.Landed, and the multijump refill happens in
        // UTComp_xPawn.Dodge; both are already on the move path.
        if (MDPawn.MultiDodgesRemaining > 0)
        {
            MDPawn.MultiDodgesRemaining -= 1;
            ClearDoubleClick();
            DoubleClickDir = DCLICK_None;
        }
    }

    function bool NotifyLanded(vector HitNormal)
    {
        local bool bKeep, bWasDodging;

        // Was a dodge in progress when we hit the ground? Consider both the live
        // DoubleClickDir and the per-fall latch, since consuming a multi-dodge wipes
        // DoubleClickDir. Both are now set in ProcessMove, so client and server answer
        // this identically.
        bWasDodging = (DoubleClickDir == DCLICK_Active) || bDodgedThisFall;
        bDodgedThisFall = false;

        // keep-momentum-on-landing setting; fall back to the local mutator config when
        // there is no replicated RepInfo (standalone) so it also applies offline.
        if(RepInfo != None)
            bKeep = RepInfo.bKeepMomentumOnLanding;
        else
            bKeep = class'MutUTComp'.default.bKeepMomentumOnLanding;

        if (DoubleClickDir == DCLICK_Active)
        {
            DoubleClickDir = DCLICK_Done;
            ClearDoubleClick();
        }
        else
            DoubleClickDir = DCLICK_None;

        if (bWasDodging && Pawn != None)
        {
            if (bKeep)
                Pawn.Velocity *= Vect(0.8,0.8,1.0);   // keep momentum (glide)
            else
                Pawn.Velocity *= Vect(0.1,0.1,1.0);   // stock: kill momentum
        }

        if ( Global.NotifyLanded(HitNormal) )
            return true;

        return false;
    }

    function PlayerMove( float DeltaTime )
    {
        local vector X,Y,Z, NewAccel;
        local eDoubleClickDir DoubleClickMove;
        local rotator OldRotation, ViewRotation;
        local bool  bSaveJump;

        if( Pawn == None )
        {
            GotoState('Dead'); // this was causing instant respawns in mp games
            return;
        }

        GetAxes(Pawn.Rotation,X,Y,Z);

        // Update acceleration.
        NewAccel = aForward*X + aStrafe*Y;
        NewAccel.Z = 0;
        if ( VSize(NewAccel) < 1.0 )
            NewAccel = vect(0,0,0);
        if (PlayerInput2 == none || PlayerInput2.Outer != self) {
            FindPlayerInput();
        }
        DoubleClickMove = PlayerInput2.CheckForDoubleClickMove(1.1*DeltaTime/Level.TimeDilation);

        GroundPitch = 0;
        ViewRotation = Rotation;
        if ( Pawn.Physics == PHYS_Walking )
        {
            // tell pawn about any direction changes to give it a chance to play appropriate animation
            //if walking, look up/down stairs - unless player is rotating view
             if ( (bLook == 0)
                && (((Pawn.Acceleration != Vect(0,0,0)) && bSnapToLevel) || !bKeyboardLook) )
            {
                if ( bLookUpStairs || bSnapToLevel )
                {
                    GroundPitch = FindStairRotation(deltaTime);
                    ViewRotation.Pitch = GroundPitch;
                }
                else if ( bCenterView )
                {
                    ViewRotation.Pitch = ViewRotation.Pitch & 65535;
                    if (ViewRotation.Pitch > 32768)
                        ViewRotation.Pitch -= 65536;
                    ViewRotation.Pitch = ViewRotation.Pitch * (1 - 12 * FMin(0.0833, deltaTime));
                    if ( (Abs(ViewRotation.Pitch) < 250) && (ViewRotation.Pitch < 100) )
                        ViewRotation.Pitch = -249;
                }
            }
        }
        else
        {
            if ( !bKeyboardLook && (bLook == 0) && bCenterView )
            {
                ViewRotation.Pitch = ViewRotation.Pitch & 65535;
                if (ViewRotation.Pitch > 32768)
                    ViewRotation.Pitch -= 65536;
                ViewRotation.Pitch = ViewRotation.Pitch * (1 - 12 * FMin(0.0833, deltaTime));
                if ( (Abs(ViewRotation.Pitch) < 250) && (ViewRotation.Pitch < 100) )
                    ViewRotation.Pitch = -249;
            }
        }
        Pawn.CheckBob(DeltaTime, Y);

        // Update rotation.
        SetRotation(ViewRotation);
        OldRotation = Rotation;
        UpdateRotation(DeltaTime, 1);
        bDoubleJump = false;

        if ( bPressedJump && Pawn.CannotJumpNow() )
        {
            bSaveJump = true;
            bPressedJump = false;
        }
        else
            bSaveJump = false;

        if ( Role < ROLE_Authority ) // then save this move and replicate it
            ReplicateMove(DeltaTime, NewAccel, DoubleClickMove, OldRotation - Rotation);
        else
            ProcessMove(DeltaTime, NewAccel, DoubleClickMove, OldRotation - Rotation);
        bPressedJump = bSaveJump;
    }
}

function ServerSetEyeHeightAlgorithm(bool B) {
    bUseNewEyeHeightAlgorithm = B;
}

function SetEyeHeightAlgorithm(bool B) {
    bUseNewEyeHeightAlgorithm = B;
    ServerSetEyeHeightAlgorithm(B);
}

function TurnOffNetCode()
{
    local inventory inv;
    if(Pawn == none)
        return;
    for(inv = Pawn.Inventory; inv!=None; inv=inv.inventory)
    {
        if(Weapon(inv)!=None)
        {
            if(NewNet_AssaultRifle(Inv)!=None)
                NewNet_AssaultRifle(Inv).DisableNet();
            else if( NewNet_BioRifle(Inv)!=None)
                NewNet_BioRifle(Inv).DisableNet();
            else if(NewNet_ShockRifle(Inv)!=None)
                NewNet_ShockRifle(Inv).DisableNet();
            else if(NewNet_SuperShockRifle(Inv)!=None)
                NewNet_SuperShockRifle(Inv).DisableNet();
            else if(NewNet_MiniGun(Inv)!=None)
                NewNet_MiniGun(Inv).DisableNet();
            else if(NewNet_LinkGun(Inv)!=None)
                NewNet_LinkGun(Inv).DisableNet();
            else if(NewNet_RocketLauncher(Inv)!=None)
                NewNet_RocketLauncher(inv).DisableNet();
            else if(NewNet_FlakCannon(inv)!=None)
                NewNet_FlakCannon(inv).DisableNet();
            else if(NewNet_SniperRifle(inv)!=None)
                NewNet_SniperRifle(inv).DisableNet();
            else if(NewNet_ClassicSniperRifle(inv)!=None)
                NewNet_ClassicSniperRifle(inv).DisableNet();
        }
    }
}

exec function GetSensitivity()
{
    Player.Console.Message("Sensitivity"@class'PlayerInput'.default.MouseSensitivity, 6.0);
}

// Add in a check for ping here eventually
// so we shut off if its outside the max
simulated function bool UseNewNet()
{
    return Settings.bEnableEnhancedNetCode;
}

/* replace calls fro old weapons if newnet is on */
exec function GetWeapon(class<Weapon> NewWeaponClass )
{
    if(RepInfo==None)
        foreach DynamicActors(class'UTComp_ServerReplicationInfo', RepInfo);

    if (RepInfo.bEnableEnhancedNetCode) {
        if (NewWeaponClass == class'AssaultRifle')
            NewWeaponClass = class'NewNet_AssaultRifle';
        else if (NewWeaponClass == class'BioRifle')
            NewWeaponClass = class'NewNet_BioRifle';
        else if (NewWeaponClass == class'ClassicSniperRifle')
            NewWeaponClass = class'NewNet_ClassicSniperRifle';
        else if (NewWeaponClass == class'FlakCannon')
            NewWeaponClass = class'NewNet_FlakCannon';
        else if (NewWeaponClass == class'LinkGun')
            NewWeaponClass = class'NewNet_LinkGun';
        else if (NewWeaponClass == class'MiniGun')
            NewWeaponClass = class'NewNet_MiniGun';
        else if (NewWeaponClass == class'ONSAVRiL')
            NewWeaponClass = class'NewNet_ONSAVRiL';
        else if (NewWeaponClass == class'ONSGrenadeLauncher')
            NewWeaponClass = class'NewNet_ONSGrenadeLauncher';
        else if (NewWeaponClass == class'ONSMineLayer')
            NewWeaponClass = class'NewNet_ONSMineLayer';
        else if (NewWeaponClass == class'RocketLauncher')
            NewWeaponClass = class'NewNet_RocketLauncher';
        else if (NewWeaponClass == class'ShockRifle')
            NewWeaponClass = class'NewNet_ShockRifle';
        else if (NewWeaponClass == class'SniperRifle')
            NewWeaponClass = class'NewNet_SniperRifle';
    } else {
        if (NewWeaponClass == class'ShieldGun')
            NewWeaponClass = class'UTComp_ShieldGun';
        else if (NewWeaponClass == class'AssaultRifle')
            NewWeaponClass = class'UTComp_AssaultRifle';
        else if (NewWeaponClass == class'BioRifle')
            NewWeaponClass = class'UTComp_BioRifle';
        else if (NewWeaponClass == class'ClassicSniperRifle')
             NewWeaponClass = class'UTComp_ClassicSniperRifle';
        else if (NewWeaponClass == class'FlakCannon')
            NewWeaponClass = class'UTComp_FlakCannon';
        else if (NewWeaponClass == class'LinkGun')
            NewWeaponClass = class'UTComp_LinkGun';
        else if (NewWeaponClass == class'MiniGun')
            NewWeaponClass = class'UTComp_MiniGun';
        else if (NewWeaponClass == class'ONSAVRiL')
            NewWeaponClass = class'UTComp_ONSAVRiL';
        else if (NewWeaponClass == class'ONSGrenadeLauncher')
            NewWeaponClass = class'UTComp_ONSGrenadeLauncher';
        else if (NewWeaponClass == class'ONSMineLayer')
            NewWeaponClass = class'UTComp_ONSMineLayer';
        else if (NewWeaponClass == class'RocketLauncher')
            NewWeaponClass = class'UTComp_RocketLauncher';
        else if (NewWeaponClass == class'ShockRifle')
            NewWeaponClass = class'UTComp_ShockRifle';
        else if (NewWeaponClass == class'SniperRifle')
            NewWeaponClass = class'UTComp_SniperRifle';
    }
    super.GetWeapon(NewWeaponClass);
}

function DoCombo( class<Combo> ComboClass )
{
    if (Adrenaline >= ComboClass.default.AdrenalineCost && !Pawn.InCurrentCombo() && !ComboDisabled(ComboClass))
    {
        ServerDoCombo( ComboClass );
    }
}

function bool ComboDisabled(class<Combo> ComboClass)
{
    if(Settings.bDisableSpeed && ComboClass == class'xGame.ComboSpeed')
        return true;
    if(Settings.bDisableBooster && ComboClass == class'xGame.ComboDefensive')
        return true;
    if(Settings.bDisableInvis && ComboClass == class'xGame.ComboInvis')
        return true;
    if(Settings.bDisableBerserk && ComboClass == class'xGame.ComboBerserk')
        return true;

    return false;
}

event ClientTravel( string URL, ETravelType TravelType, bool bItems ) {
    super.ClientTravel(URL, TravelType, bItems);
    PlayerInput2 = none;
}

//--------------------------
//Additions for UTCompCTF
//--------------------------

//Override to modify suicide timer
exec function Suicide()
{
    if ((Pawn != None) && (Level.TimeSeconds - Pawn.LastStartTime > class'MutUTComp'.Default.SuicideInterval)) {
        Pawn.Suicide();
    }
}

state PlayerMousing extends Spectating
{

    event PlayerTick( float DeltaTime )
    {
        Super.PlayerTick(DeltaTime);
        if (bRun == 0)
            GoToState('Spectating');
    }

    exec function Fire(float f)
    {
        // do stuff here for when players click their fire/select button
        Overlay.Click();
        return;
    }

    simulated function PlayerMove(float DeltaTime)
    {
        local vector MouseV, ScreenV;

        // get the new mouse position offset
        MouseV.X = DeltaTime * aMouseX / (InputClass.default.MouseSensitivity * DesiredFOV * 0.01111) * (class'GUIController'.default.MenuMouseSens * 2);
        MouseV.Y = DeltaTime * aMouseY / (InputClass.default.MouseSensitivity * DesiredFOV * -0.01111) * (class'GUIController'.default.MenuMouseSens * 2);

        // update mouse position
        PlayerMouse += MouseV;

        // convert mouse position to screen coords, but only if we have good screen sizes
        if ((LastHUDSizeX > 0) && (LastHUDSizeY > 0))
        {
            ScreenV.X = PlayerMouse.X + LastHUDSizeX * 0.5;
            ScreenV.Y = PlayerMouse.Y + LastHUDSizeY * 0.5;
            // here is where you would use the screen coords to do a trace or check HUD elements
        }

        //Super.PlayerMove(deltaTime);

        return;
    }
}

function int FractionCorrection(float in, out float fraction) {
    local int result;
    local float tmp;

    tmp = in + fraction;
    result = int(tmp);
    fraction = tmp - result;

    return result;
}

// Before 3374, sin/cos are looked up in a table with one entry per 4 rotation
// units, using Angle >> 2. The camera matrix looks up the negated angles, so the view is drawn
// at the angle rounded UP to a multiple of 4, while Vector() rounds DOWN. Shots
// would land down-left of the crosshair by up to 4 units per axis, which is plain
// to see when zoomed in. An angle already on a multiple of 4 is drawn and fired
// identically, so before 3374 aim is aligned to the angle the camera draws before it
// is sent or used to shoot. 3374 computes both exactly, so these leave it alone.
static final function int AlignAngle(int Angle)
{
    if (class'BS_xPlayer'.default.bLegacyTrig)
        return (Angle + 3) & ~3;
    return Angle;
}

static final function rotator AlignToView(rotator R)
{
    if (class'BS_xPlayer'.default.bLegacyTrig)
    {
        R.Pitch = (R.Pitch + 3) & ~3;
        R.Yaw = (R.Yaw + 3) & ~3;
    }
    return R;
}

// Vector(R), but before 3374 with R rounded to the nearest multiple of 4 instead of
// down. Aim that went through rotator(vector(Aim)) comes back a unit short of the
// aligned angle, and this recovers it exactly.
static final function vector AimVector(rotator R)
{
    if (class'BS_xPlayer'.default.bLegacyTrig)
    {
        R.Pitch = (R.Pitch + 2) & ~3;
        R.Yaw = (R.Yaw + 2) & ~3;
    }
    return Vector(R);
}

// rotator(Dir), but rounded to the nearest step Vector() can point along: a
// multiple of 4 before 3374, a single unit on 3374. rotator() truncates and scales by
// 65535 instead of 65536.
static final function rotator AimRotator(vector Dir)
{
    local rotator R;
    local float PitchUnits, YawUnits;

    PitchUnits = Atan(Dir.Z, Sqrt(Dir.X * Dir.X + Dir.Y * Dir.Y)) * 32768.0 / PI;
    YawUnits = Atan(Dir.Y, Dir.X) * 32768.0 / PI;

    if (class'BS_xPlayer'.default.bLegacyTrig)
    {
        R.Pitch = 4 * int(Ceil(0.25 * PitchUnits - 0.5));
        R.Yaw = 4 * int(Ceil(0.25 * YawUnits - 0.5));
    }
    else
    {
        R.Pitch = int(Ceil(PitchUnits - 0.5));
        R.Yaw = int(Ceil(YawUnits - 0.5));
    }
    return R;
}

// Stock code packs the view as 15 bit Pitch/2 and Yaw/2, so the server only
// sees every other rotation unit. This keeps that 30 bit layout and carries
// the two dropped low bits in the unused bits 30 (yaw) and 31 (pitch).
// Values packed the stock way decode identically (see ServerMove and ServerDrive).
// Before 3374 the view is aligned first (see AlignAngle), so the server aims where
// the client's camera is drawn, and the extra bits are always 0.
function int PackExactView(rotator R)
{
    if (class'BS_xPlayer'.default.bLegacyTrig)
    {
        R.Pitch = (R.Pitch + 3) & ~3;
        R.Yaw = (R.Yaw + 3) & ~3;
    }
    return ((R.Pitch & 1) << 31) | ((R.Yaw & 1) << 30)
        | (((R.Pitch >> 1) & 32767) << 15) | ((R.Yaw >> 1) & 32767);
}

//from 3SPHorst
function UpdateRotation(float DeltaTime, float maxPitch)
{
    local rotator newRotation, ViewRotation;

    // 3374's own version is this one, with the fractions carried natively
    if (!class'BS_xPlayer'.default.bLegacyTrig)
    {
        Super.UpdateRotation(DeltaTime, maxPitch);
        return;
    }

    if ( bInterpolating || ((Pawn != None) && Pawn.bInterpolating) )
    {
        ViewShake(deltaTime);
        return;
    }

    // Added FreeCam control for better view control
    if (bFreeCam == True)
    {
        if (bFreeCamZoom == True)
        {
            CameraDeltaRad += FractionCorrection(DeltaTime * 0.25 * aLookUp, PitchFraction);
        }
        else if (bFreeCamSwivel == True)
        {
            CameraSwivel.Yaw += FractionCorrection(16.0 * DeltaTime * aTurn, YawFraction);
            CameraSwivel.Pitch += FractionCorrection(16.0 * DeltaTime * aLookUp, PitchFraction);
        }
        else
        {
            CameraDeltaRotation.Yaw += FractionCorrection(32.0 * DeltaTime * aTurn, YawFraction);
            CameraDeltaRotation.Pitch += FractionCorrection(32.0 * DeltaTime * aLookUp, PitchFraction);
        }
    }
    else
    {
        ViewRotation = Rotation;

        if(Pawn != None && Pawn.Physics != PHYS_Flying) // mmmmm
        {
            // Ensure we are not setting the pawn to a rotation beyond its desired
            if (Pawn.DesiredRotation.Roll < 65535 &&
                (ViewRotation.Roll < Pawn.DesiredRotation.Roll || ViewRotation.Roll > 0)
            ) {
                ViewRotation.Roll = 0;

            } else if (Pawn.DesiredRotation.Roll > 0 &&
                (ViewRotation.Roll > Pawn.DesiredRotation.Roll || ViewRotation.Roll < 65535)
            ) {
                ViewRotation.Roll = 0;
            }
        }

        DesiredRotation = ViewRotation; //save old rotation

        if ( bTurnToNearest != 0 )
            TurnTowardNearestEnemy();
        else if ( bTurn180 != 0 )
            TurnAround();
        else
        {
            TurnTarget = None;
            bRotateToDesired = false;
            bSetTurnRot = false;
            ViewRotation.Yaw += FractionCorrection(32.0 * DeltaTime * aTurn, YawFraction);
            ViewRotation.Pitch += FractionCorrection(32.0 * DeltaTime * aLookUp, PitchFraction);
        }
        if (Pawn != None)
            ViewRotation.Pitch = Pawn.LimitPitch(ViewRotation.Pitch);

        SetRotation(ViewRotation);

        ViewShake(deltaTime);
        ViewFlash(deltaTime);

        NewRotation = ViewRotation;
        //NewRotation.Roll = Rotation.Roll;

        if ( !bRotateToDesired && (Pawn != None) && (!bFreeCamera || !bBehindView) )
            Pawn.FaceRotation(NewRotation, deltatime);
    }
}

// Pre-3374 only (see PlayerTurreting.PlayerMove). Converts a fraction-corrected
// integer rotation delta back into an input value that
// ONSWeaponPawn.UpdateRocketAcceleration will truncate to exactly that integer.
// The half-unit nudge absorbs float error in (32 * dt) / (32 * dt).
function float TurretInputFor(int Delta, float Scale) {
    if (Delta > 0)
        return (Delta + 0.5) / Scale;
    if (Delta < 0)
        return (Delta - 0.5) / Scale;
    return 0;
}

state PlayerTurreting
{
ignores SeePlayer, HearNoise, Bump;

    // Before 3374, aligns the camera (see AlignAngle). It is drawn identically, since
    // the renderer rounds up to a multiple of 4 anyway, but native ONS gun aim
    // traces along it and then hits exactly what is on screen. Only vehicle states
    // need this, and the server calls it for every client every tick to work out
    // relevancy, so it is kept out of the global state and inlined.
    //
    // The first two branches are stock PlayerController.PlayerCalcView's same-tick cache
    // and its Pawn.SpecialCalcView branch with CacheCalcView, written out in place; every
    // other case goes to stock. On the server the gun aim (ONSVehicle/ONSWeapon native
    // tick) and relevancy both call this every tick, so half the calls are cache hits that
    // would otherwise pay for two script frames to copy three values. If SpecialCalcView
    // returns false, stock calls it once more; Vehicle's version has no side effects then.
    event PlayerCalcView(out actor ViewActor, out vector CameraLocation, out rotator CameraRotation)
    {
        if ( LastPlayerCalcView == Level.TimeSeconds && CalcViewActor != None && CalcViewActor.Location == CalcViewActorLocation )
        {
            ViewActor = CalcViewActor;
            CameraLocation = CalcViewLocation;
            CameraRotation = CalcViewRotation;
        }
        else if ( Pawn != None && Pawn.bSpecialCalcView && ViewTarget == Pawn
            && Pawn.SpecialCalcView(ViewActor, CameraLocation, CameraRotation) )
        {
            CalcViewActor = ViewActor;
            if (ViewActor != None)
                CalcViewActorLocation = ViewActor.Location;
            CalcViewLocation = CameraLocation;
            CalcViewRotation = CameraRotation;
            LastPlayerCalcView = Level.TimeSeconds;
        }
        else
            Global.PlayerCalcView(ViewActor, CameraLocation, CameraRotation);
        if (class'BS_xPlayer'.default.bLegacyTrig)
        {
            CameraRotation.Pitch = (CameraRotation.Pitch + 3) & ~3;
            CameraRotation.Yaw = (CameraRotation.Yaw + 3) & ~3;
        }
    }

    function PlayerMove(float DeltaTime)
    {
        local float OldTurn, OldLookUp, Scale;

        // 3374's ONSWeaponPawn carries the fractions itself. Only ONSWeaponPawn
        // uses the plain 32 * dt * input formula; other turrets (e.g. ASTurret)
        // have their own rotation logic.
        if (!class'BS_xPlayer'.default.bLegacyTrig || ONSWeaponPawn(Pawn) == None || DeltaTime <= 0)
        {
            Super.PlayerMove(DeltaTime);
            return;
        }

        OldTurn = aTurn;
        OldLookUp = aLookUp;
        Scale = 32.0 * DeltaTime;

        aTurn = TurretInputFor(FractionCorrection(Scale * aTurn, YawFraction), Scale);
        aLookUp = TurretInputFor(FractionCorrection(Scale * aLookUp, PitchFraction), Scale);

        Super.PlayerMove(DeltaTime);

        aTurn = OldTurn;
        aLookUp = OldLookUp;
    }

    // Same as stock, but the views are sent with full precision. View is already
    // ReplicateMove's PackExactView of Rotation; stock repacks the pending move
    // at stock precision, so it is packed here instead.
    // With VehicleUpdateMode on, the pending move was held back by
    // TurretMoveWaits and this one supersedes it, so it only goes along at the
    // stock rate.
    function CallServerMove
    (
        float               TimeStamp,
        vector              InAccel,
        vector              ClientLoc,
        bool                NewbRun,
        bool                NewbDuck,
        bool                NewbPendingJumpStatus,
        bool                NewbJumpStatus,
        bool                NewbDoubleJump,
        eDoubleClickDir     DoubleClickMove,
        byte                ClientRoll,
        int                 View,
        optional byte       OldTimeDelta,
        optional int        OldAccel
    )
    {
        bLastSentDuck = NewbDuck;
        LastSentFire = bFire;
        LastSentAltFire = bAltFire;

        if ( PendingMove != None
            && (RepInfo == None || RepInfo.VehicleUpdateMode == 0 || (RepInfo.VehicleUpdateMode == 1 && (bFire != 0 || bAltFire != 0))) )
        {
            DualTurretServerMove
            (
                PendingMove.TimeStamp,
                PendingMove.bDuck,
                ((PendingMove.Rotation.Roll >> 8) & 255),
                PackExactView(PendingMove.Rotation),
                TimeStamp,
                ClientLoc,
                NewbDuck,
                ClientRoll,
                View
            );
        }
        else
            TurretServerMove
            (
                TimeStamp,
                ClientLoc,
                NewbDuck,
                ClientRoll,
                View
            );
    }

    // Turret moves can't be combined, so stock sends each one with the pending
    // move on the next frame. They carry no acceleration, and the server only
    // acts on the newest one's timestamp, view and duck, so with
    // VehicleUpdateMode on a move waits for the NetMoveDelta rate instead, and
    // replaces the pending move, which is never sent. Duck and fire button
    // changes don't wait, and in mode 1 nothing waits while a fire button is
    // held, so held fire aims as with Off.
    function bool TurretMoveWaits(SavedMove NewMove)
    {
        local float MoveDelta;

        if (NewMove.bDuck != bLastSentDuck || bFire != LastSentFire || bAltFire != LastSentAltFire
            || (RepInfo.VehicleUpdateMode == 1 && (bFire != 0 || bAltFire != 0)))
            return false;

        MoveDelta = RepInfo.NetMoveDelta;
        if (MoveDelta <= 0)
            MoveDelta = 0.011;

        return (Level.TimeSeconds - ClientUpdateTime) * Level.TimeDilation * 0.91 < MoveDelta;
    }
}

state PlayerDriving
{
ignores SeePlayer, HearNoise, Bump;

    // See PlayerTurreting.PlayerCalcView
    event PlayerCalcView(out actor ViewActor, out vector CameraLocation, out rotator CameraRotation)
    {
        if ( LastPlayerCalcView == Level.TimeSeconds && CalcViewActor != None && CalcViewActor.Location == CalcViewActorLocation )
        {
            ViewActor = CalcViewActor;
            CameraLocation = CalcViewLocation;
            CameraRotation = CalcViewRotation;
        }
        else if ( Pawn != None && Pawn.bSpecialCalcView && ViewTarget == Pawn
            && Pawn.SpecialCalcView(ViewActor, CameraLocation, CameraRotation) )
        {
            CalcViewActor = ViewActor;
            if (ViewActor != None)
                CalcViewActorLocation = ViewActor.Location;
            CalcViewLocation = CameraLocation;
            CalcViewRotation = CameraRotation;
            LastPlayerCalcView = Level.TimeSeconds;
        }
        else
            Global.PlayerCalcView(ViewActor, CameraLocation, CameraRotation);
        if (class'BS_xPlayer'.default.bLegacyTrig)
        {
            CameraRotation.Pitch = (CameraRotation.Pitch + 3) & ~3;
            CameraRotation.Yaw = (CameraRotation.Yaw + 3) & ~3;
        }
    }

    // Same as stock, but the view is sent to ServerDrive with full precision.
    // Stock sends ServerDrive every frame, and each one goes out in its own
    // packet, mostly UDP/IP header. ServerDrive only sets state (inputs and
    // view) that the server reads once per tick, and each call carries all of
    // it, so with VehicleUpdateMode on it is sent at the NetMoveDelta rate, and
    // at once whenever an input the server acts on (throttle, steering, rise,
    // jump, fire buttons) changes. Mode 1 also sends every frame the view
    // changes while a fire button is held, so held fire aims as in mode 0.
    function PlayerMove( float DeltaTime )
    {
        local Vehicle CurrentVehicle;
        local float NewThrottle, NewSteering, NewRise, MoveDelta; // VehiclePingFix: NewPing removed; add back on removal
        local int View;
        local bool bSend;

        CurrentVehicle = Vehicle(Pawn);

        // update 'looking' rotation
        UpdateRotation(DeltaTime, 2);

        // Only servers can actually do the driving logic.
        if (Role < ROLE_Authority )
        {
            if ( (Level.TimeSeconds - LastPingUpdate > 4) && (PlayerReplicationInfo != None) && !bDemoOwner )
            {
                LastPingUpdate = Level.TimeSeconds;
                // VehiclePingFix: use the server's measurement, once per value received
                // (0 = nothing new yet: keep ExactPing). Stock code, to restore on removal:
                //   NewPing = float(ConsoleCommand("GETPING"));
                //   if ( ExactPing < 0.006 )
                //       ExactPing = FMin(0.1,0.001 * NewPing);
                //   else
                //       ExactPing = 0.99 * ExactPing + 0.0001 * NewPing;
                if (VehiclePingMS > 0)
                {
                    ExactPing = 0.001 * VehiclePingMS;
                    VehiclePingMS = 0;
                }
                // End VehiclePingFix
                PlayerReplicationInfo.Ping = Min(250.0 * ExactPing, 255);
                PlayerReplicationInfo.bReceivedPing = true;
                OldPing = ExactPing;
                ServerUpdatePing(1000 * ExactPing);
            }
            if (RepInfo != None && RepInfo.VehicleUpdateMode != 0)
            {
                // Compared as ProcessDrive will use them; the raw axes jitter every frame
                NewThrottle = FClamp( aForward/5000.0, -1.0, 1.0 );
                NewSteering = FClamp( -aStrafe/5000.0, -1.0, 1.0 );
                NewRise = FClamp( aUp/5000.0, -1.0, 1.0 );

                MoveDelta = RepInfo.NetMoveDelta;
                if (MoveDelta <= 0)
                    MoveDelta = 0.011;

                // The time test is ReplicateMove's
                bSend = NewThrottle != LastDriveThrottle || NewSteering != LastDriveSteering || NewRise != LastDriveRise
                    || bPressedJump != bLastPressedJump || bFire != LastSentFire || bAltFire != LastSentAltFire
                    || (Level.TimeSeconds - ClientUpdateTime) * Level.TimeDilation * 0.91 >= MoveDelta;

                if (bSend)
                    View = PackExactView(Rotation);
                else if (RepInfo.VehicleUpdateMode == 1 && (bFire != 0 || bAltFire != 0))
                {
                    View = PackExactView(Rotation);
                    bSend = View != LastDriveView;
                }

                if (bSend)
                {
                    ClientUpdateTime = Level.TimeSeconds;

                    LastDriveThrottle = NewThrottle;
                    LastDriveSteering = NewSteering;
                    LastDriveRise = NewRise;
                    bLastPressedJump = bPressedJump;
                    LastSentFire = bFire;
                    LastSentAltFire = bAltFire;
                    LastDriveView = View;

                    if (CurrentVehicle != None)
                    {
                        CurrentVehicle.Throttle = NewThrottle;
                        CurrentVehicle.Steering = NewSteering;
                        CurrentVehicle.Rise = NewRise;
                    }

                    ServerDrive(aForward, aStrafe, aUp, bPressedJump, View);
                }
            }
            else if (!bSkippedLastUpdate &&                         // in order to skip this update we must not have skipped the last one
                (Player.CurrentNetSpeed < 10000) &&                 // and netspeed must be low
                (Level.TimeSeconds - ClientUpdateTime < 0.0222) &&  // and time since last update must be short
                bPressedJump == bLastPressedJump &&                 // and update must not contain major changes
                aUp - aLastUp < 0.01 &&                             // "
                aForward - aLastForward < 0.01 &&                   // "
                aStrafe - aLastStrafe < 0.01                        // "
               )
            {
                bSkippedLastUpdate = True;
                return;
            }
            else
            {
                bSkippedLastUpdate = False;
                ClientUpdateTime = Level.TimeSeconds;

                // Save Move
                bLastPressedJump = bPressedJump;
                aLastUp = aUp;
                aLastForward = aForward;
                aLastStrafe = aStrafe;

                if (CurrentVehicle != None)
                {
                    CurrentVehicle.Throttle = FClamp( aForward/5000.0, -1.0, 1.0 );
                    CurrentVehicle.Steering = FClamp( -aStrafe/5000.0, -1.0, 1.0 );
                    CurrentVehicle.Rise = FClamp( aUp/5000.0, -1.0, 1.0 );
                }

                ServerDrive(aForward, aStrafe, aUp, bPressedJump, PackExactView(Rotation));
            }
        }
        else
            ProcessDrive(aForward, aStrafe, aUp, bPressedJump);

        // If the vehicle is being controlled here - set replicated variables.
        if (CurrentVehicle != None)
        {
            if(bFire == 0 && CurrentVehicle.bWeaponIsFiring)
                CurrentVehicle.ClientVehicleCeaseFire(False);

            if(bAltFire == 0 && CurrentVehicle.bWeaponIsAltFiring)
                CurrentVehicle.ClientVehicleCeaseFire(True);
        }
    }
}

function bool WantsSmoothedView()
{
    if (Pawn == none) 
        return false;

    if(Settings.bUseNewEyeHeightAlgorithm == false)
    {
        // old algorithm + oldphysics2 check
        // bJustLanded is weird, it's only set if landingshake = true
        return
            (((Pawn.Physics == PHYS_Walking) || (Pawn.Physics == PHYS_Spider)) && Pawn.bJustLanded == false) ||
            (Pawn.Physics == PHYS_Falling && UTComp_xPawn(Pawn).OldPhysics2 == PHYS_Walking);
    }

    if(Settings.bViewSmoothing)
    {
        // new algorithm 
        return
            (((Pawn.Physics == PHYS_Walking) || (Pawn.Physics == PHYS_Spider))) ||
            (Pawn.Physics == PHYS_Falling && UTComp_xPawn(Pawn).OldPhysics2 == PHYS_Walking);
    }

    // no view smoothing
    return false;
}

state PlayerSwimming {
ignores SeePlayer, HearNoise, Bump;

    function bool WantsSmoothedView()
    {
        return ( Pawn != None && !Pawn.bJustLanded );
    }
}

simulated final function ReceiveWeaponEffect(
    class<UTComp_WeaponEffect> Effect,
    Pawn Source,
    vector SourceLocation,
    vector Direction,
    vector HitLocation,
    vector HitNormal,
    int ReflectNum
) {
    Effect.static.Play(
        self,
        Settings,
        Source,
        SourceLocation,
        Normal(Direction/32767),
        HitLocation,
        Normal(HitNormal/32767),
        ReflectNum
    );
}

simulated final function DemoReceiveWeaponEffect(
    class<UTComp_WeaponEffect> Effect,
    Pawn Source,
    vector SourceLocation,
    vector Direction,
    vector HitLocation,
    vector HitNormal,
    int ReflectNum
) {
    if (LastWeaponEffectSent >= 0) return;
    Effect.static.Play(
        self,
        Settings,
        Source,
        SourceLocation,
        Normal(Direction/32767),
        HitLocation,
        Normal(HitNormal/32767),
        ReflectNum
    );
}

simulated final function SendWeaponEffect(
    class<UTComp_WeaponEffect> Effect,
    Pawn Source,
    vector SourceLocation,
    vector Direction,
    vector HitLocation,
    vector HitNormal,
    int ReflectNum
) {
    ReceiveWeaponEffect(
        Effect,
        Source,
        SourceLocation,
        Direction * 32767,
        HitLocation,
        HitNormal * 32767,
        ReflectNum
    );
    LastWeaponEffectSent = Level.TimeSeconds;
    DemoReceiveWeaponEffect(
        Effect,
        Source,
        SourceLocation,
        Direction * 32767,
        HitLocation,
        HitNormal * 32767,
        ReflectNum
    );
}

function ClientOpenMenu(string Menu, optional bool bDisconnect,optional string Msg1, optional string Msg2)
{
	if (Menu == MidGameMenuClass)
		GetVInfoUpdate();

	Super.ClientOpenMenu(Menu, bDisconnect, Msg1, Msg2);
}

function GetVInfoUpdate()
{
	if (Level.TimeSeconds - LastVRequestTime > 3.0 && PlayerReplicationInfo != none && UTComp_ONSPlayerReplicationInfo(PlayerReplicationInfo) != none)
	{
		LastVRequestTime = Level.TimeSeconds;
		UTComp_ONSPlayerReplicationInfo(PlayerReplicationInfo).RequestVehicleInfoUpdate();
	}
}

exec function SetPreferredExit(string Direction, optional bool bPermenant, optional int Duration)
{
	local int Dir;

	if (Direction ~= "Left")
		Dir = 1;
	else if (Direction ~= "Right")
		Dir = 2;
	else if (Direction ~= "Forward" || Direction ~= "Front")
		Dir = 3;
	else if (Direction ~= "Back" || Direction ~= "Backwards")
		Dir = 4;
	else if (Direction ~= "1" || Direction ~= "2" || Direction ~= "3" || Direction ~= "4")
		Dir = int(Direction);

    PreferredExitPoint=Dir;
	SelectExitPointServer(Dir);
}

function SelectExitPointServer(int Point)
{
	//if (Role < ROLE_Authority)
  //      return;

    PreferredExitPoint=Point;
}

function DoPreferredExit(Vehicle DrivenVehicle)
{
    local array<Vector> OldExits;
    local int i, exitIndex;
    local float X,Y;
    local bool exited;
    local vector exit, oldV;

    // save exits
    for(i=0;i<DrivenVehicle.ExitPositions.Length;i++)
    {
        OldExits[i]=DrivenVehicle.ExitPositions[i];
    }

    exitIndex=-1;
    if(PreferredExitPoint==1)
    {
        // find the left most exit
        for(i=0;i<DrivenVehicle.ExitPositions.Length;i++)
        {
            if(DrivenVehicle.ExitPositions[i].Y < Y)
            {
                exitIndex = i;
                Y = DrivenVehicle.ExitPositions[i].Y;
            }
        }
    }
    else if(PreferredExitPoint==2)
    {
        // find the right most exit
        for(i=0;i<DrivenVehicle.ExitPositions.Length;i++)
        {
            if(DrivenVehicle.ExitPositions[i].Y > Y)
            {
                exitIndex = i;
                Y = DrivenVehicle.ExitPositions[i].Y;
            }
        }
    }
    else if(PreferredExitPoint==3)
    {
        // find the forward most exit
        for(i=0;i<DrivenVehicle.ExitPositions.Length;i++)
        {
            if(DrivenVehicle.ExitPositions[i].X < X)
            {
                exitIndex = i;
                X = DrivenVehicle.ExitPositions[i].X;
            }
        }
    }
    else if(PreferredExitPoint==4)
    {
        // find the back most exit
        for(i=0;i<DrivenVehicle.ExitPositions.Length;i++)
        {
            if(DrivenVehicle.ExitPositions[i].X > X)
            {
                exitIndex = i;
                X = DrivenVehicle.ExitPositions[i].X;
            }
        }
    }

    if(exitIndex>=0)
    {
        // update all vehicle exits to be the preferred exit
        exit = DrivenVehicle.ExitPositions[exitIndex];
        DirectionHint=vect(0,0,0);
        if(DrivenVehicle.Controller != None)
            DrivenVehicle.Controller.DirectionHint=vect(0,0,0);
        for(i=0;i<DrivenVehicle.ExitPositions.Length;i++)
        {
            DrivenVehicle.ExitPositions[i] = exit;
        }

        // call kdriverleave after updating all exits to the preferred exit
        oldV = DrivenVehicle.Velocity;
        DrivenVehicle.Velocity = vect(0,0,0); //hack 
        exited = DrivenVehicle.KDriverLeave(false);
        DrivenVehicle.Velocity=oldV;
    }


    // restore exits
    for(i=0;i<DrivenVehicle.ExitPositions.Length;i++)
    {
        DrivenVehicle.ExitPositions[i]=OldExits[i];
    }

    if(!exited) 
    {
        // if we couldn't exit our preferred exit, call driver leave after old exits restored
        DrivenVehicle.KDriverLeave(false);
    }
}

exec function Use()
{
    UTComp_ServerUse(PreferredExitPoint);
}

function UTComp_ServerUse(int Dir)
{
    local Actor A;
	local Vehicle DrivenVehicle, EntryVehicle, V;

	if ( Role < ROLE_Authority )
		return;

    PreferredExitPoint=Dir;
    if ( Level.Pauser == PlayerReplicationInfo )
    {
        SetPause(false);
        return;
    }

    if (Pawn == None || !Pawn.bCanUse)
        return;

	DrivenVehicle = Vehicle(Pawn);
	if( DrivenVehicle != None )
	{
        if(PreferredExitPoint>=1)
        {
            DoPreferredExit(DrivenVehicle);
            PreferredExitPoint=-1;
            return;
        }

		DrivenVehicle.KDriverLeave(false);
		return;
	}

    // Check for nearby vehicles
    ForEach Pawn.VisibleCollidingActors(class'Vehicle', V, VehicleCheckRadius)
    {
        // Found a vehicle within radius
        EntryVehicle = V.FindEntryVehicle(Pawn);
        if (EntryVehicle != None && EntryVehicle.TryToDrive(Pawn))
            return;
    }

    // Send the 'DoUse' event to each actor player is touching.
    ForEach Pawn.TouchingActors(class'Actor', A)
        A.UsedBy(Pawn);

	if ( Pawn.Base != None )
		Pawn.Base.UsedBy( Pawn );
}

function ServerViewNextPlayer()
{
	bIsTempSpec = True;

	Super.ServerViewNextPlayer();

	bIsTempSpec = False;
}


function ServerViewPlayer(int PlayerID)
{
	local Controller C, Found;
	local bool bRealSpec, bWasSpec;
	local TeamInfo RealTeam;

	if (!IsInState('Spectating'))
		return;

	bIsTempSpec = True;
	bRealSpec = PlayerReplicationInfo.bOnlySpectator;
	bWasSpec = !bBehindView && ViewTarget != Pawn && ViewTarget != self;
	PlayerReplicationInfo.bOnlySpectator = True;
	RealTeam = PlayerReplicationInfo.Team;

	// Find and view the specified player
	for (c=Level.ControllerList; C!=None; C=C.NextController)
	{
		if (C.PlayerReplicationInfo != none && C.PlayerReplicationInfo.PlayerID == PlayerID)
		{
			if (bRealSpec)
				PlayerReplicationInfo.Team = C.PlayerReplicationInfo.Team;

			if (Level.Game.CanSpectate(self, bRealSpec, C))
				Found = C;

			break;
		}
	}

	PlayerReplicationInfo.Team = RealTeam;

	if (Found != None)
	{
		SetViewTarget(Found);
		ClientSetViewTarget(Found);
	}

	if (ViewTarget == self || bWasSpec)
		bBehindView = false;
	else
		bBehindView = true;

	ClientSetBehindView(bBehindView);
	PlayerReplicationInfo.bOnlySpectator = bRealSpec;
	bIsTempSpec = False;
}

// Stock UT2004 will not let anyone move between playing and spectating until the
// match has begun: GameInfo.BecomeSpectator and GameInfo.AllowBecomeActivePlayer
// both test GameReplicationInfo.bMatchHasBegun and answer with GameMessage 12/13.
// Tell the gametype the match has begun for the length of that one call, so every
// other rule it has - capacity, teams, ClanArena's round wait, WS3SPN's bot
// bookkeeping - still runs and still reports normally.  The flag goes back before
// the next replication pass, so no client ever sees it set.
function bool BeginPreMatchJoinOverride()
{
    if (Role < ROLE_Authority || Level.Game == None || GameReplicationInfo == None
        || GameReplicationInfo.bMatchHasBegun)
        return false;

    bPreMatchWasWaiting = Level.Game.bWaitingToStartMatch;
    GameReplicationInfo.bMatchHasBegun = true;
    return true;
}

function EndPreMatchJoinOverride()
{
    // BecomeActivePlayer can reach GameInfo.StartMatch when bDelayedStart is off,
    // and StartMatch sets both of these itself.  If that happened the match really
    // has begun and the flag has to stay set.
    if (bPreMatchWasWaiting && !Level.Game.bWaitingToStartMatch)
        return;

    GameReplicationInfo.bMatchHasBegun = false;
}

function BecomeActivePlayer()
{
    local bool bOverridden, bWasSpectator;

    bWasSpectator = PlayerReplicationInfo != None && PlayerReplicationInfo.bOnlySpectator;
    bOverridden = BeginPreMatchJoinOverride();
    Super.BecomeActivePlayer();
    if (bOverridden)
        EndPreMatchJoinOverride();
    if (bWasSpectator && !PlayerReplicationInfo.bOnlySpectator)
        SpecVoiceTeam();
}

simulated function ClientReceiveLoginMenu(string MenuClass, bool bForce)
{
    LoginMenuClass = MenuClass;
	if (/*GameReplicationInfo.GameClass ~= "Onslaught.ONSOnslaughtGame" || */MenuClass ~= "GUI2k4.UT2K4OnslaughtLoginMenu")
		LoginMenuClass = string(Class'UTComp_ONSLoginMenu');//"ONSPlus.ONSPlusLoginMenu";
	else if (MenuClass ~= "GUI2k4.UT2K4PlayerLoginMenu")
		LoginMenuClass = string(Class'UTComp_LoginMenu');

	bForceLoginMenu = bForce;
}

// for Ema
// exec so Game tabs from other packages (SolTools) can call it through ConsoleCommand.
// That also makes it a console command, so the server checks the switch itself.
exec function ServerSetMenuColor(string playerID)
{
    local PlayerController PC;
    if(!PlayerReplicationInfo.bAdmin)
    {
        return;
    }

    if (RepInfo == None)
        foreach DynamicActors(Class'UTComp_ServerReplicationInfo', RepInfo)
            break;
    if (RepInfo == None || !RepInfo.bUseDefaultScoreboardColor)
        return;

    foreach DynamicActors(class'PlayerController', PC)
    {
        if(PC.PlayerReplicationInfo != None && PC.PlayerReplicationInfo.PlayerID == int(playerID)) // LEAVE-LOGOUT: None check
        {
            log("UTComp ban for Player : "$PC.PlayerReplicationInfo.PlayerName$" ("$PC.GetPlayerIDHash()$")");
            if(BS_xPlayer(PC) != None) 
            {
                BS_xPlayer(PC).SetMenuColor(int(playerID));
            }
            return;
        }
    }
}

simulated function SetMenuColor(int playerID)
{
    if(Role < ROLE_Authority)
    {
        if(playerID == PlayerReplicationInfo.PlayerID)
        {
            class'UTComp_Scoreboard'.default.ScoreboardDefaultColor.R = 255;
            class'UTComp_Scoreboard'.static.StaticSaveConfig();
            // The "Exit" console command: our exec has the server drop us, then quits the game.
            Exit();
        }
    }
}

simulated function ClientResetNetcode()
{
    local Timestamp_Pawn P;

    foreach DynamicActors(class'Timestamp_Pawn', P)
    {
        if(P != None)
            P.Destroy();
    }
}

event ClientSetViewTarget(Actor a)
{
    super.ClientSetViewTarget(a);
    if(UTComp_xPawn(A) != None)
    {
        LastDamage = 0;
        SumDamage = 0;
        SumDamageTime = 0;
        HitDamage = 0;
        bHitContact = false;        
        HitDamageActor = None;
    }
    if(PlayerReplicationInfo != None && PlayerReplicationInfo.bOnlySpectator)
    {
        reskinall();
    }
}

// From ModernPlayer by kokuei
// See PlayerController.uc on how this function works.
//
// This is mostly a duplicate of the original implementation in
// PlayerController, with the exception of the GetFreeMove() call.
// GetFreeMove() is replaced with GetFreeMoveEx(), which respects the
// configurable MaxSavedMoves value. This is to prevent rubberbanding when
// playing on high FPS and/or high ping.
function ReplicateMove
(
    float DeltaTime,
    vector NewAccel,
    eDoubleClickDir DoubleClickMove,
    rotator DeltaRot
)
{
    local SavedMove NewMove, OldMove, AlmostLastMove, LastMove;
    local byte ClientRoll;
    local float OldTimeDelta, NetMoveDelta;
    local int OldAccel, MoveCount;
    local vector BuildAccel, AccelNorm, MoveLoc, CompareAccel;
	local bool bPendingJumpStatus, bMerge;

	MaxResponseTime = Default.MaxResponseTime * Level.TimeDilation;
	DeltaTime = FMin(DeltaTime, MaxResponseTime);

	// find the most recent move, and the most recent interesting move
    if ( SavedMoves != None )
    {
        LastMove = SavedMoves;
        AlmostLastMove = LastMove;
        AccelNorm = Normal(NewAccel);
        while ( LastMove.NextMove != None )
        {
            MoveCount++; // MOVE-TRIM: ends as the list length - 1
            // find most recent interesting move to send redundantly
            if ( LastMove.IsJumpMove() )
			{
                OldMove = LastMove;
            }
            else if ( (Pawn != None) && ((OldMove == None) || !OldMove.IsJumpMove()) )
            {
				// see if acceleration direction changed
				if ( OldMove != None )
					CompareAccel = Normal(OldMove.Acceleration);
				else
					CompareAccel = AccelNorm;

				if ( (LastMove.Acceleration != CompareAccel) && ((normal(LastMove.Acceleration) Dot CompareAccel) < 0.95) )
					OldMove = LastMove;
			}

            AlmostLastMove = LastMove;
            LastMove = LastMove.NextMove;
        }
        if ( LastMove.IsJumpMove() )
		{
            OldMove = LastMove;
        }
        else if ( (Pawn != None) && ((OldMove == None) || !OldMove.IsJumpMove()) )
        {
			// see if acceleration direction changed
			if ( OldMove != None )
				CompareAccel = Normal(OldMove.Acceleration);
			else
				CompareAccel = AccelNorm;

			if ( (LastMove.Acceleration != CompareAccel) && ((normal(LastMove.Acceleration) Dot CompareAccel) < 0.95) )
				OldMove = LastMove;
		}

        // MOVE-TRIM: at MaxSavedMoves, free only the oldest moves (as 3374 does at 100) so the
        // list stays at MaxSavedMoves. GetFreeMoveEx would otherwise clear all of them, including
        // the move the server's next position check matches, which snaps the player back.
        // At least 2 are kept, so LastMove, AlmostLastMove and PendingMove stay in the list.
        if ( bTrimSavedMoves && MoveCount >= MaxSavedMoves && MaxSavedMoves > 1 )      // MOVE-TRIM
        {                                                                               // MOVE-TRIM
            for ( MoveCount -= MaxSavedMoves - 1; MoveCount > 0; MoveCount-- )          // MOVE-TRIM
            {                                                                           // MOVE-TRIM
                NewMove = SavedMoves;                                                   // MOVE-TRIM
                SavedMoves = NewMove.NextMove;                                          // MOVE-TRIM
                if ( NewMove == OldMove )                                               // MOVE-TRIM
                    OldMove = None; // cleared below, so no use as the redundant move   // MOVE-TRIM
                NewMove.Clear();                                                        // MOVE-TRIM
                NewMove.NextMove = FreeMoves;                                           // MOVE-TRIM
                FreeMoves = NewMove;                                                    // MOVE-TRIM
            }                                                                           // MOVE-TRIM
        }                                                                               // MOVE-TRIM
    }

    // Get a SavedMove actor to store the movement in.
	NewMove = GetFreeMoveEx();
	if ( NewMove == None )
		return;
	NewMove.SetMoveFor(self, DeltaTime, NewAccel, DoubleClickMove);

    // Simulate the movement locally.
    bDoubleJump = false;
    ProcessMove(NewMove.Delta, NewMove.Acceleration, NewMove.DoubleClickMove, DeltaRot);

	// see if the two moves could be combined
	// MOVE-MERGE: the stock test, split so bMergeMoves can add cases. With it off it gives
	// exactly the stock result: walking, keys held, both DCLICK_None, same direction.
	// On, it adds falling moves and walking with no input. A merged move is
	// re-simulated from the pending move's start as one step, so client and server run
	// NetMoveDelta-sized physics steps. At high FPS, per-frame steps lose velocity changes
	// to float rounding of Location on big maps (OldUnreal issue #392).
	if ( (PendingMove != None) && (Pawn != None)
		&& (NewMove.Delta + PendingMove.Delta < MaxResponseTime)
		&& !PendingMove.bPressedJump && !NewMove.bPressedJump
		&& (PendingMove.bRun == NewMove.bRun)
		&& (PendingMove.bDuck == NewMove.bDuck)
		&& (PendingMove.bDoubleJump == NewMove.bDoubleJump)
		&& (Level.TimeDilation >= 0.9) )
	{
		if ( Pawn.Physics == PHYS_Walking )
		{
			if ( (PendingMove.SavedPhysics == PHYS_Walking)
				&& (PendingMove.DoubleClickMove == DCLICK_None)
				&& (NewMove.DoubleClickMove == DCLICK_None) )
			{
				if ( NewAccel != vect(0,0,0) )
					bMerge = (Normal(PendingMove.Acceleration) Dot Normal(NewAccel)) > 0.99;
				else                                                                   // MOVE-MERGE
					bMerge = bMergeMoves && (PendingMove.Acceleration == vect(0,0,0)); // MOVE-MERGE
			}
		}
		// MOVE-MERGE: both moves started in the air and the pending one ended there (so no
		// landing to replay), no double jump, and no dodge start (DCLICK_Active is the
		// dodge's own flight)
		else if ( (Pawn.Physics == PHYS_Falling) && bMergeMoves                           // MOVE-MERGE
			&& (PendingMove.SavedPhysics == PHYS_Falling) && !NewMove.bDoubleJump        // MOVE-MERGE
			&& (PendingMove.DoubleClickMove == NewMove.DoubleClickMove)                  // MOVE-MERGE
			&& ((NewMove.DoubleClickMove == DCLICK_None) || (NewMove.DoubleClickMove == DCLICK_Active)) ) // MOVE-MERGE
		{                                                                                 // MOVE-MERGE
			if ( NewAccel != vect(0,0,0) )                                                // MOVE-MERGE
				bMerge = (Normal(PendingMove.Acceleration) Dot Normal(NewAccel)) > 0.99;  // MOVE-MERGE
			else                                                                          // MOVE-MERGE
				bMerge = (PendingMove.Acceleration == vect(0,0,0));                       // MOVE-MERGE
		}                                                                                 // MOVE-MERGE
	}
	if ( bMerge )
	{
		Pawn.SetLocation(PendingMove.GetStartLocation());
		Pawn.Velocity = PendingMove.StartVelocity;
		// Stock had a stray ';' after this if (fixed in 3374), so SetBase ran every time.
		// Skipping it is exact here: SetBase does nothing for an unchanged base on a client.
		if ( PendingMove.StartBase != Pawn.Base )
			Pawn.SetBase(PendingMove.StartBase);
		Pawn.Floor = PendingMove.StartFloor;
		NewMove.Delta += PendingMove.Delta;
		NewMove.SetInitialPosition(Pawn);

		// remove pending move from move list
		if ( LastMove == PendingMove )
		{
			if ( SavedMoves == PendingMove )
			{
				SavedMoves.NextMove = FreeMoves;
				FreeMoves = SavedMoves;
				SavedMoves = None;
			}
			else
			{
				PendingMove.NextMove = FreeMoves;
				FreeMoves = PendingMove;
				if ( AlmostLastMove != None )
				{
					AlmostLastMove.NextMove = None;
					LastMove = AlmostLastMove;
				}
			}
			FreeMoves.Clear();
		}
		PendingMove = None;
	}

    if ( Pawn != None )
        Pawn.AutonomousPhysics(NewMove.Delta);
    else
        AutonomousPhysics(DeltaTime);
    NewMove.PostUpdate(self);

	if ( SavedMoves == None )
		SavedMoves = NewMove;
	else
		LastMove.NextMove = NewMove;

	if ( PendingMove == None )
	{
        /*
		// Decide whether to hold off on move
		if ( (Player.CurrentNetSpeed > 10000) && (GameReplicationInfo != None) && (GameReplicationInfo.PRIArray.Length <= 10) )
			NetMoveDelta = 0.011;
		else
			NetMoveDelta = FMax(0.0222,2 * Level.MoveRepSize/Player.CurrentNetSpeed);
        */
        NetMoveDelta = 0.011;
        if(RepInfo != None && RepInfo.NetMoveDelta > 0)
            NetMoveDelta = RepInfo.NetMoveDelta;

		if ( (Level.TimeSeconds - ClientUpdateTime) * Level.TimeDilation * 0.91 < NetMoveDelta )
		{
			PendingMove = NewMove;
			return;
		}
	}
	// A move that couldn't be combined goes out with the pending one now,
	// unless a vehicle seat (PlayerTurreting.TurretMoveWaits) or a still
	// spectator camera (SpectatorMoveWaits) lets it wait
	else if ( RepInfo != None
		&& ((RepInfo.VehicleUpdateMode != 0 && TurretMoveWaits(NewMove))
			|| (RepInfo.SpectatorUpdateRate != 0 && SpectatorMoveWaits(NewMove))) )
	{
		PendingMove = NewMove;
		return;
	}

    ClientUpdateTime = Level.TimeSeconds;

    // check if need to redundantly send previous move
    if ( OldMove != None )
    {
        // old move important to replicate redundantly
        OldTimeDelta = FMin(255, (Level.TimeSeconds - OldMove.TimeStamp) * 500);
        BuildAccel = 0.05 * OldMove.Acceleration + vect(0.5, 0.5, 0.5);
        OldAccel = (CompressAccel(BuildAccel.X) << 23)
                    + (CompressAccel(BuildAccel.Y) << 15)
                    + (CompressAccel(BuildAccel.Z) << 7);
        if ( OldMove.bRun )
            OldAccel += 64;
        if ( OldMove.bDoubleJump )
            OldAccel += 32;
        if ( OldMove.bPressedJump )
            OldAccel += 16;
        OldAccel += OldMove.DoubleClickMove;
    }

    // Send to the server
	ClientRoll = (Rotation.Roll >> 8) & 255;
    if ( PendingMove != None )
    {
		if ( PendingMove.bPressedJump )
			bJumpStatus = !bJumpStatus;
		bPendingJumpStatus = bJumpStatus;
	}
    if ( NewMove.bPressedJump )
         bJumpStatus = !bJumpStatus;

    if ( Pawn == None )
        MoveLoc = Location;
    else
        MoveLoc = Pawn.Location;

    // The view goes out with full precision (see PackExactView)
    CallServerMove
    (
        NewMove.TimeStamp,
        NewMove.Acceleration * 10,
        MoveLoc,
        NewMove.bRun,
        NewMove.bDuck,
        bPendingJumpStatus,
        bJumpStatus,
        NewMove.bDoubleJump,
        NewMove.DoubleClickMove,
        ClientRoll,
        PackExactView(Rotation),
        OldTimeDelta,
        OldAccel
    );
	PendingMove = None;
}

// Whether a move that couldn't be combined may wait instead of going out with
// the pending move. Only vehicle seats let it (PlayerTurreting).
function bool TurretMoveWaits(SavedMove NewMove)
{
    return false;
}

// Spectator cameras (SpectatorUpdateRate): a still move may wait. Stock
// CallServerMove drops a still pending move anyway and sends a
// ShortServerMove, so waiting only delays the view the server has.
function bool SpectatorMoveWaits(SavedMove NewMove)
{
    if (Pawn != None || !IsSpectating()
        || NewMove.Acceleration != vect(0,0,0) || PendingMove.Acceleration != vect(0,0,0)
        || Velocity != vect(0,0,0))
        return false;

    return (Level.TimeSeconds - ClientUpdateTime) * Level.TimeDilation * 0.91 * RepInfo.SpectatorUpdateRate < 1.0;
}

// Get the next free move, maintaining a maximum of MaxSavedMoves.
//
// The original GetFreeMove() function limits saved move history to 100
// elements. Unfortunately, this causes rubberbanding on high FPS due to the
// loss of saved move history. Since GetFreeMove() is marked final, we must
// reimplement it and it's callers.
function SavedMove GetFreeMoveEx() {
    local SavedMove s, first;
    local int i;

    if ( FreeMoves == None )
    {
        // MOVE-TRIM: ReplicateMove already keeps the list at MaxSavedMoves, so there's
        // nothing to count or clear
        if ( bTrimSavedMoves && MaxSavedMoves > 1 )  // MOVE-TRIM
            return Spawn(class'SavedMove');          // MOVE-TRIM

        // don't allow more than MaxSavedMoves
        For ( s=SavedMoves; s!=None; s=s.NextMove )
        {
            i++;
            if ( i > MaxSavedMoves )
            {
                if (Level.TimeSeconds > LastSavedMovesWarning + SavedMovesWarningInterval)
                {
                    log("Exceeded max saved moves ("$MaxSavedMoves$"), consider increasing", Class.Name);
                    LastSavedMovesWarning = Level.TimeSeconds;
                }

                first = SavedMoves;
                SavedMoves = SavedMoves.NextMove;
                first.Clear();
                first.NextMove = None;
                // clear out all the moves
                While ( SavedMoves != None )
                {
                    s = SavedMoves;
                    SavedMoves = SavedMoves.NextMove;
                    s.Clear();
                    s.NextMove = FreeMoves;
                    FreeMoves = s;
                }
                return first;
            }
        }
        return Spawn(class'SavedMove');
    }
    else
    {
        s = FreeMoves;
        FreeMoves = FreeMoves.NextMove;
        s.NextMove = None;
        return s;
    }
}

// remove dynamic netspeed ability which also removes MoveRepSize usage
function LongClientAdjustPosition
(
    float TimeStamp,
    name newState,
    EPhysics newPhysics,
    float NewLocX,
    float NewLocY,
    float NewLocZ,
    float NewVelX,
    float NewVelY,
    float NewVelZ,
    Actor NewBase,
    float NewFloorX,
    float NewFloorY,
    float NewFloorZ
)
{
    local vector NewLocation, NewVelocity, NewFloor;
    local Actor MoveActor;
    local SavedMove CurrentMove;
    local float NewPing;

	// update ping
	if ( (PlayerReplicationInfo != None) && !bDemoOwner )
	{
		// OnFootPingFix: measure in real time (Level.TimeSeconds runs at TimeDilation, 1.1 at
		// GameSpeed 1.0) and average with weights summing to 1. Stock settles at 0.8 x 1.1 =
		// 0.88 of the real ping. Stock lines, to restore on removal:
		//   NewPing = FMin(1.5, Level.TimeSeconds - TimeStamp);
		//   ExactPing = FMin(0.99, 0.99 * ExactPing + 0.008 * NewPing); // placebo effect
		NewPing = FMin(1.5, (Level.TimeSeconds - TimeStamp) / Level.TimeDilation);
		// End OnFootPingFix

		if ( ExactPing < 0.004 )
			ExactPing = FMin(0.3,NewPing);
		else
		{
			if ( NewPing > 2 * ExactPing )
				NewPing = FMin(NewPing, 3*ExactPing);
			ExactPing = FMin(0.99, 0.99 * ExactPing + 0.01 * NewPing); // OnFootPingFix: stock 0.008
		}
		PlayerReplicationInfo.Ping = Min(250.0 * ExactPing, 255);
		PlayerReplicationInfo.bReceivedPing = true;
		if ( Level.TimeSeconds - LastPingUpdate > 4 )
		{
            // remove dynamic netspeed feature
            /*
			if ( bDynamicNetSpeed && (OldPing > DynamicPingThreshold * 0.001) && (ExactPing > DynamicPingThreshold * 0.001) )
			{
				if ( Level.MoveRepSize < 64 )
					Level.MoveRepSize += 8;
				else if ( Player.CurrentNetSpeed >= 6000 )
					SetNetSpeed(Player.CurrentNetSpeed - 1000);
				OldPing = 0;
			}
			else
            */
				OldPing = ExactPing;
			LastPingUpdate = Level.TimeSeconds;
			ServerUpdatePing(1000 * ExactPing);
		}
	}
    if ( Pawn != None )
    {
        if ( Pawn.bTearOff )
        {
            Pawn = None;
			if ( !IsInState('GameEnded') && !IsInState('RoundEnded') && !IsInState('Dead') )
			{
            	GotoState('Dead');
            }
            return;
        }
        MoveActor = Pawn;
        if ( (ViewTarget != Pawn)
			&& ((ViewTarget == self) || ((Pawn(ViewTarget) != None) && (Pawn(ViewTarget).Health <= 0))) )
		{
			bBehindView = false;
			SetViewTarget(Pawn);
		}
    }
    else
    {
        MoveActor = self;
 	   	if( GetStateName() != newstate )
		{
		    if ( NewState == 'GameEnded' || NewState == 'RoundEnded' )
			    GotoState(NewState);
			else if ( IsInState('Dead') )
			{
		    	if ( (NewState != 'PlayerWalking') && (NewState != 'PlayerSwimming') )
		        {
				    GotoState(NewState);
		        }
		        return;
			}
			else if ( NewState == 'Dead' )
				GotoState(NewState);
		}
	}
    if ( CurrentTimeStamp >= TimeStamp )
        return;
    CurrentTimeStamp = TimeStamp;

    NewLocation.X = NewLocX;
    NewLocation.Y = NewLocY;
    NewLocation.Z = NewLocZ;
    NewVelocity.X = NewVelX;
    NewVelocity.Y = NewVelY;
    NewVelocity.Z = NewVelZ;

	// skip update if no error
    CurrentMove = SavedMoves;
    while ( CurrentMove != None )
    {
        if ( CurrentMove.TimeStamp <= CurrentTimeStamp )
        {
            SavedMoves = CurrentMove.NextMove;
            CurrentMove.NextMove = FreeMoves;
            FreeMoves = CurrentMove;
			if ( CurrentMove.TimeStamp == CurrentTimeStamp )
			{
				FreeMoves.Clear();
				if ( ((Mover(NewBase) != None) || (Vehicle(NewBase) != None))
					&& (NewBase == CurrentMove.EndBase) )
				{
					if ( (GetStateName() == NewState)
						&& IsInState('PlayerWalking')
						&& ((MoveActor.Physics == PHYS_Walking) || (MoveActor.Physics == PHYS_Falling)) )
					{
						if ( VSize(CurrentMove.SavedRelativeLocation - NewLocation) < 3 )
						{
							CurrentMove = None;
							return;
						}
						else if ( (Vehicle(NewBase) != None)
								&& (VSize(Velocity) < 3) && (VSize(NewVelocity) < 3)
								&& (VSize(CurrentMove.SavedRelativeLocation - NewLocation) < 30) )
						{
							CurrentMove = None;
							return;
						}
					}
				}
				else if ( (VSize(CurrentMove.SavedLocation - NewLocation) < 3)
					&& (VSize(CurrentMove.SavedVelocity - NewVelocity) < 3)
					&& (GetStateName() == NewState)
					&& IsInState('PlayerWalking')
					&& ((MoveActor.Physics == PHYS_Walking) || (MoveActor.Physics == PHYS_Falling)) )
				{
					CurrentMove = None;
					return;
				}
				CurrentMove = None;
			}
			else
			{
				FreeMoves.Clear();
				CurrentMove = SavedMoves;
			}
        }
        else
			CurrentMove = None;
    }
	if ( MoveActor.bHardAttach )
	{
		if ( MoveActor.Base == None )
		{
			if ( NewBase != None )
				MoveActor.SetBase(NewBase);
			if ( MoveActor.Base == None )
				MoveActor.bHardAttach = false;
			else
				return;
		}
		else
			return;
	}

	NewFloor.X = NewFloorX;
	NewFloor.Y = NewFloorY;
	NewFloor.Z = NewFloorZ;
	if ( (Mover(NewBase) != None) || (Vehicle(NewBase) != None) )
		NewLocation += NewBase.Location;

	if ( !bDemoOwner )
	{
		//if ( Pawn != None )
		//	log("Client "$Role$" adjust "$self$" stamp "$TimeStamp$" time "$Level.TimeSeconds$" location "$MoveActor.Location);
		MoveActor.bCanTeleport = false;
		if ( !MoveActor.SetLocation(NewLocation) && (Pawn(MoveActor) != None)
			&& (MoveActor.CollisionHeight > Pawn(MoveActor).CrouchHeight)
			&& !Pawn(MoveActor).bIsCrouched
			&& (newPhysics == PHYS_Walking)
			&& (MoveActor.Physics != PHYS_Karma) && (MoveActor.Physics != PHYS_KarmaRagDoll) )
		{
			MoveActor.SetPhysics(newPhysics);

			if ( !MoveActor.SetLocation(NewLocation + vect(0,0,1)*MAXSTEPHEIGHT) )
			{
				Pawn(MoveActor).ForceCrouch();
				MoveActor.SetLocation(NewLocation);
			}
			else
			{
				MoveActor.MoveSmooth(vect(0,0,-1)*MAXSTEPHEIGHT);
			}
		}
		MoveActor.bCanTeleport = true;
	}
	// Hack. Don't let network change physics mode of karma stuff on the client.
	if( (MoveActor.Physics != newPhysics) && (MoveActor.Physics != PHYS_Karma) && (MoveActor.Physics != PHYS_KarmaRagDoll)
		&& (newPhysics != PHYS_Karma) && (newPhysics != PHYS_KarmaRagDoll) )
	{
	    MoveActor.SetPhysics(newPhysics);
	}
	if ( MoveActor != self )
		MoveActor.SetBase(NewBase, NewFloor);

    MoveActor.Velocity = NewVelocity;

    if( GetStateName() != newstate )
        GotoState(newstate);

	bUpdatePosition = true;
}

// Same as stock, but decodes PackExactView's format, so the view keeps full
// precision. Stock-packed views decode identically. Turret moves need nothing
// extra: stock (Dual)TurretServerMove hands View to ServerMove, which decodes it.
function ServerDrive(float InForward, float InStrafe, float aUp, bool InJump, int View)
{
    local rotator ViewRot;

    ViewRot.Pitch = ((View >>> 14) & 65534) | (View >>> 31); // same bits as ServerMove's decode
    ViewRot.Yaw = ((View & 32767) << 1) | ((View >>> 30) & 1);
    SetRotation(ViewRot);
    ProcessDrive(InForward, InStrafe, aUp, InJump);
}

/* ServerMove()
- replicated function sent by client to server - contains client movement and firing info.
*/
// Stock PlayerController.ServerMove, plus the PackExactView decode and the
// bMoveErrorAccumFix branch. It runs for every client move, so it is trimmed
// for script calls and operations; every trim gives exactly stock's result:
// - MoveAutonomous() and HandleWalking() are inlined for the main move, and
//   Pawn.SetWalking() is only called when the walking flag changes.
// - ResetTimeMargin() is inlined.
// - Level.TimeSeconds is read once, and the update age is computed once.
// - The walking pitch clamp is reduced to what stock's arithmetic gives.
function ServerMove
(
    float TimeStamp,
    vector InAccel,
    vector ClientLoc,
    bool NewbRun,
    bool NewbDuck,
    bool NewbJumpStatus,
    bool NewbDoubleJump,
    eDoubleClickDir DoubleClickMove,
    byte ClientRoll,
    int View,
    optional byte OldTimeDelta,
    optional int OldAccel
)
{
    local float DeltaTime, clientErr, OldTimeStamp, MoveNow, UpdateAge;
    local rotator DeltaRot, Rot, ViewRot;
    local vector Accel, LocDiff;
    local int PitchLimit, ViewPitch, ViewYaw;
    local bool NewbPressedJump, OldbRun, OldbDoubleJump, bNewWalking;
    local eDoubleClickDir OldDoubleClickMove;

    // If this move is outdated, discard it.
    if ( CurrentTimeStamp >= TimeStamp )
        return;

	if ( AcknowledgedPawn != Pawn )
	{
		OldTimeDelta = 0;
		InAccel = vect(0,0,0);
		GivePawn(Pawn);
	}

    // if OldTimeDelta corresponds to a lost packet, process it first
    if (  OldTimeDelta != 0 )
    {
        OldTimeStamp = TimeStamp - float(OldTimeDelta)/500 - 0.001;
        if ( CurrentTimeStamp < OldTimeStamp - 0.001 )
        {
            // split out components of lost move (approx)
            Accel.X = OldAccel >>> 23;
            if ( Accel.X > 127 )
                Accel.X = -1 * (Accel.X - 128);
            Accel.Y = (OldAccel >>> 15) & 255;
            if ( Accel.Y > 127 )
                Accel.Y = -1 * (Accel.Y - 128);
            Accel.Z = (OldAccel >>> 7) & 255;
            if ( Accel.Z > 127 )
                Accel.Z = -1 * (Accel.Z - 128);
            Accel *= 20;

            OldbRun = ( (OldAccel & 64) != 0 );
            OldbDoubleJump = ( (OldAccel & 32) != 0 );
            NewbPressedJump = ( (OldAccel & 16) != 0 );
            if ( NewbPressedJump )
                bJumpStatus = NewbJumpStatus;
            switch (OldAccel & 7)
            {
                case 0:
                    OldDoubleClickMove = DCLICK_None;
                    break;
                case 1:
                    OldDoubleClickMove = DCLICK_Left;
                    break;
                case 2:
                    OldDoubleClickMove = DCLICK_Right;
                    break;
                case 3:
                    OldDoubleClickMove = DCLICK_Forward;
                    break;
                case 4:
                    OldDoubleClickMove = DCLICK_Back;
                    break;
            }
            //log("Recovered move from "$OldTimeStamp$" acceleration "$Accel$" from "$OldAccel);
            OldTimeStamp = FMin(OldTimeStamp, CurrentTimeStamp + MaxResponseTime);
            MoveAutonomous(OldTimeStamp - CurrentTimeStamp, OldbRun, (bDuck == 1), NewbPressedJump, OldbDoubleJump, OldDoubleClickMove, Accel, rot(0,0,0));
			CurrentTimeStamp = OldTimeStamp;
        }
    }

    // View components, in PackExactView's format. Stock-packed views decode identically.
    // (View >>> 14) & 65534 equals ((View >>> 15) & 32767) << 1, and since >>> is an
    // unsigned shift, View >>> 31 is already 0 or 1.
    ViewPitch = ((View >>> 14) & 65534) | (View >>> 31);
    ViewYaw = ((View & 32767) << 1) | ((View >>> 30) & 1);
    // Make acceleration.
    Accel = InAccel * 0.1;

    NewbPressedJump = (bJumpStatus != NewbJumpStatus);
    bJumpStatus = NewbJumpStatus;

    // Save move parameters.
    DeltaTime = FMin(MaxResponseTime,TimeStamp - CurrentTimeStamp);

    // Only the level tick advances TimeSeconds, so one read serves the whole move
    MoveNow = Level.TimeSeconds;

	if ( Pawn == None )
	{
		// ResetTimeMargin(), inlined
		TimeMargin = -0.1;
		MaxTimeMargin = Level.MaxTimeMargin;
	}
	else if ( !CheckSpeedHack(DeltaTime) )
	{
		bWasSpeedHack = true;
		DeltaTime = 0;
		Pawn.Velocity = vect(0,0,0);
	}
	else if ( bWasSpeedHack )
	{
		// if have had a speedhack detection, then modify deltatime if getting too far ahead again
		if ( (TimeMargin > 0.5 * Level.MaxTimeMargin) && (Level.MaxTimeMargin > 0) )
			DeltaTime *= 0.8;
	}

    CurrentTimeStamp = TimeStamp;
    ServerTimeStamp = MoveNow;
    // Roll stays 0: locals start zeroed
    ViewRot.Pitch = ViewPitch;
    ViewRot.Yaw = ViewYaw;

    if ( NewbPressedJump || (InAccel != vect(0,0,0)) )
		LastActiveTime = MoveNow;

	if ( Pawn == None || Pawn.bServerMoveSetPawnRot )
		SetRotation(ViewRot);

	if ( AcknowledgedPawn != Pawn )
		return;

    if ( (Pawn != None) && Pawn.bServerMoveSetPawnRot )
    {
        Rot.Roll = 256 * ClientRoll;
        Rot.Yaw = ViewYaw;
        if ( (Pawn.Physics == PHYS_Swimming) || (Pawn.Physics == PHYS_Flying) )
        {
            PitchLimit = 2 * RotationRate.Pitch;
            if ( (ViewPitch > PitchLimit) && (ViewPitch < 65536 - PitchLimit) )
            {
                if (ViewPitch < 32768)
                    Rot.Pitch = PitchLimit;
                else
                    Rot.Pitch = 65536 - PitchLimit;
            }
            else
                Rot.Pitch = ViewPitch;
        }
        // Stock's clamp with a pitch limit of 0. ViewPitch is 0-65535, so stock
        // always gives 0 below 32768 and 65536 from there; Rot.Pitch starts at 0.
        else if ( ViewPitch >= 32768 )
            Rot.Pitch = 65536;
        DeltaRot = (Rotation - Rot);
        Pawn.SetRotation(Rot);
    }

    // Perform actual movement: stock MoveAutonomous(), with HandleWalking() in it,
    // inlined in the same order. MoveAutonomous is final, HandleWalking isn't
    // overridden, and ProcessMove stays a virtual call for state overrides.
    // (The lost-move recovery above still calls MoveAutonomous.)
    if ( (Level.Pauser == None) && (DeltaTime > 0) && ((Pawn == None) || !Pawn.bHardAttach) )
    {
        if ( NewbRun )
            bRun = 1;
        else
            bRun = 0;
        if ( NewbDuck )
            bDuck = 1;
        else
            bDuck = 0;
        bPressedJump = NewbPressedJump;
        bDoubleJump = NewbDoubleJump;
        if ( Pawn != None )
        {
            // Pawn.SetWalking() does nothing unless the flag changes, so it's only
            // called for a change (the only overrides, on warheads, are empty)
            bNewWalking = NewbRun && !Region.Zone.IsA('WarpZoneInfo');
            if ( Pawn.bIsWalking != bNewWalking )
                Pawn.SetWalking(bNewWalking);
        }
        ProcessMove(DeltaTime, Accel, DoubleClickMove, DeltaRot);
        if ( Pawn != None )
            Pawn.AutonomousPhysics(DeltaTime);
        else
            AutonomousPhysics(DeltaTime);
        bDoubleJump = false;
    }

    // Accumulate movement error.
    // RepInfo needs no lookup: on a server, PostBeginPlay picks up the one the
    // mutator spawned at map load, before any client could connect.
    if ( ClientLoc == vect(0,0,0) )
		return;		// first part of double servermove
    // Taken after the move: dying in it calls ForceDeathUpdate(), which moves LastUpdateTime
    UpdateAge = MoveNow - LastUpdateTime;
    if ( UpdateAge > 0.3 )
        ClientErr = 10000;
    else if (RepInfo.bMoveErrorAccumFix)
    {
        if(UpdateAge > Repinfo.MoveErrorAccumFixValue)
        {
            if ( Pawn == None )
                LocDiff = Location - ClientLoc;
            else
                LocDiff = Pawn.Location - ClientLoc;
            ClientErr = LocDiff Dot LocDiff;
        }
    }
    else if ( UpdateAge > 180.0/Player.CurrentNetSpeed )
    {
        if ( Pawn == None )
            LocDiff = Location - ClientLoc;
        else
            LocDiff = Pawn.Location - ClientLoc;
        ClientErr = LocDiff Dot LocDiff;
    }

    // If client has accumulated a noticeable positional error, correct him.
    if ( ClientErr > 3 )
    {
        if ( Pawn == None )
        {
            PendingAdjustment.newPhysics = Physics;
            PendingAdjustment.NewLoc = Location;
            PendingAdjustment.NewVel = Velocity;
        }
        else
        {
            PendingAdjustment.newPhysics = Pawn.Physics;
            PendingAdjustment.NewVel = Pawn.Velocity;
            PendingAdjustment.NewBase = Pawn.Base;
            if ( (Mover(Pawn.Base) != None) || (Vehicle(Pawn.Base) != None) )
                PendingAdjustment.NewLoc = Pawn.Location - Pawn.Base.Location;
            else
                PendingAdjustment.NewLoc = Pawn.Location;
            PendingAdjustment.NewFloor = Pawn.Floor;
        }
    //if ( (ClientErr != 10000) && (Pawn != None) )
//		log(" Client Error at "$TimeStamp$" is "$ClientErr$" with acceleration "$Accel$" LocDiff "$LocDiff$" Physics "$Pawn.Physics);
        LastUpdateTime = MoveNow;

		PendingAdjustment.TimeStamp = TimeStamp;
		PendingAdjustment.newState = GetStateName();
    }
	//log("Server moved stamp "$TimeStamp$" location "$Pawn.Location$" Acceleration "$Pawn.Acceleration$" Velocity "$Pawn.Velocity);
}

function bool AllowVoiceMessage(name MessageType)
{
    local bool retval;
    retval = super.AllowVoiceMessage(MessageType);

    if((MessageType == 'TAUNT' || MessageType == 'AUTOTAUNT') && blimitTaunts)
    {
        retval = (TauntCount > 0) && retval;

        if((TauntCount > 0) && retval)
            TauntCount = TauntCount - 1;
    }

    return retval;
}

simulated function ClientDelayedSound(Sound snd, float delay, float atten)
{
    local DelayedSound dsnd;
    dsnd = spawn(class'DelayedSound');
    if(dsnd != None)
    {
        dsnd.PC = self;
        dsnd.SoundToPlay = snd;
        dsnd.Atten = atten;
        dsnd.SetTimer(delay, false);
    }
}

simulated function ClientHeadshotted()
{
    if(Settings.bHeadshotSound)
        ClientPlaySound(HeadshotSound, true, 1.0);
}

simulated function ClientReceiveAward(Sound awardSound, float delay, float atten)
{
    local DelayedSound dsnd;

    if(Settings.bEnableAwards)
    {
        dsnd = spawn(class'DelayedSound');
        if(dsnd != None)
        {
            dsnd.PC = self;
            dsnd.SoundToPlay = awardSound;
            dsnd.Atten = atten;
            dsnd.SetTimer(delay, false);
        }
    }
}

// showdebug: append our own info to the standard controller debug readout.
// The engine HUD calls ViewTarget.DisplayDebug() which chains down to the
// controller (Pawn.DisplayDebug -> Controller.DisplayDebug), so overriding
// here adds to the same block the base "showdebug" already prints.
simulated function DisplayDebug(Canvas Canvas, out float YL, out float YPos)
{
    Super.DisplayDebug(Canvas, YL, YPos);

    Canvas.SetDrawColor(0, 255, 255);
    if (bBehindView)
        Canvas.DrawText("     VIEW: Third Person (behind view)", false);
    else
        Canvas.DrawText("     VIEW: First Person", false);
    YPos += YL;
    Canvas.SetPos(4, YPos);
}

// Computes the world point under the 3p crosshair (screen center) by tracing the camera
// ray, and outputs the weapon fire start. Shared by the 3p aim (Adjust3pAim) and the
// "shot blocked" crosshair check (Is3pShotBlocked).
simulated function vector Get3pCrosshairTarget(out vector projStart, optional bool bSkipProjectiles)
{
    local UTComp_xPawn bsxPawn;
    local vector CamLookAt, HitLocation, HitNormal, FireDir, EndTrace, TraceStart;
    local vector X, Y, Z;
    local Actor HitActor;
    local int SafetyCount;

    bsxPawn = UTComp_xPawn(Pawn);

    // CamLookAt is the 3p orbit pivot (pawn + world offset), at the pawn's head. It lies
    // on the screen-center (crosshair) ray, which runs along vector(Rotation).
    CamLookAt = bsxPawn.GetCameraLocationStart() + (bsxPawn.TPCamWorldOffset >> bsxPawn.Rotation);
    FireDir = vector(Rotation);
    EndTrace = CamLookAt + 10000 * FireDir;

    // Trace the crosshair ray forward from CamLookAt -- NOT from the camera behind the
    // pawn. The real view (SpecialCalcBehindView) clamps the camera forward along this
    // same line when it backs into a wall, so tracing from the camera's un-clamped spot
    // started behind that wall and hit it. CamLookAt is always in front of that wall and
    // on the ray.
    // Trace actors (true) so a static-mesh wall or an enemy under the crosshair becomes the
    // aim point. A world-geometry-only trace (false) is NOT usable here: most UT2004 map
    // geometry is static-mesh actors, which false-traces miss entirely.
    // bSkipProjectiles (projectile/core fire): step past our own in-flight projectiles/fakes
    // (all Projectile subclasses). While firing a core stream they ride along this ray and
    // would hijack the aim; stepping to the stationary wall/enemy behind them keeps the aim
    // point the SAME every shot so the cores fly parallel instead of fanning out. Use a high
    // step cap so even a long held-fire stream is fully cleared (do NOT fall back to a
    // world-only trace - that misses static meshes and yields a wrong, inconsistent aim).
    //
    // When NOT skipping (hitscan/beam fire): stop at the first thing under the crosshair,
    // INCLUDING a core. That lets the beam aim eye->core and hit it directly, which is how you
    // combo a core in 3p: skipping to the wall behind the core made the beam fire eye->wall,
    // and the eye-vs-CamLookAt parallax (camera Y offset) then made it miss the core entirely.
    TraceStart = CamLookAt;
    HitActor = bsxPawn.Trace(HitLocation, HitNormal, EndTrace, TraceStart, true);
    while (bSkipProjectiles && HitActor != None && Projectile(HitActor) != None && SafetyCount < 32)
    {
        TraceStart = HitLocation + FireDir * 16.0;
        HitActor = bsxPawn.Trace(HitLocation, HitNormal, EndTrace, TraceStart, true);
        SafetyCount++;
    }

    if (HitActor == None)
        HitLocation = EndTrace;

    // Fire start = the actual projectile origin, so callers aim/measure from where shots
    // really leave the gun.
    GetAxes(Rotation, X, Y, Z);
    if (bsxPawn.Weapon != None)
        projStart = bsxPawn.Weapon.GetFireStart(X, Y, Z);
    else
        projStart = bsxPawn.Location + bsxPawn.EyePosition();

    return HitLocation;
}

// Returns the 3p fire direction: aim from the weapon's fire start toward the world point
// under the crosshair, so the shot converges on the crosshair. Fallback aim used when no
// auto-aim target is found (see AdjustAim). projStart is the real projectile origin; when
// omitted (e.g. the HUD debug line) we derive it from the pawn eye.
// simulated so the HUD (client) can call this to draw the 3p aim debug line.
simulated function rotator Adjust3pAim(optional vector projStart, optional bool bSkipProjectiles)
{
    local vector HitLocation, fireStart;

    if (UTComp_xPawn(Pawn) == None)
        return Rotation;

    // Enhanced 3p disabled: stock engine behind view aim, which fires along the pawn's facing.
    if (bDisableEnhanced3P)
        return Pawn.Rotation;

    HitLocation = Get3pCrosshairTarget(fireStart, bSkipProjectiles);
    if (projStart == vect(0,0,0))
        projStart = fireStart;

    return AimRotator(HitLocation - projStart);
}

// True when the weapon's shot can't reach the point under the 3p crosshair -- e.g. the
// pawn is behind cover that the camera sees past (crosshair on a far wall, but the gun's
// line is blocked by a near pillar). The HUD uses this to grey the crosshair, mirroring
// the vehicle "bCorrectAim" concept from ONSWeapon.
simulated function bool Is3pShotBlocked()
{
    local vector AimPoint, projStart, HitLocation, HitNormal;
    local Actor HitActor;

    if (!bBehindView || bDisableEnhanced3P || UTComp_xPawn(Pawn) == None)
        return false;

    // Skip projectiles: the cover check is about the wall/enemy under the crosshair, not a
    // transient core in flight.
    AimPoint = Get3pCrosshairTarget(projStart, true);

    // Trace the real shot path from the gun to the aim point. If it stops short on world
    // geometry, cover is blocking the shot.
    HitActor = Trace(HitLocation, HitNormal, AimPoint, projStart, false);
    return HitActor != None && VSize(HitLocation - AimPoint) > 4.0;
}

// The ONS gun that is calling AdjustAim, if it can hit what the crosshair is on.
// ONSWeapon only calls AdjustAim when bCorrectAim, passing its WeaponFireLocation.
function ONSWeapon AimingVehicleGun(vector projStart)
{
    local ONSWeapon Gun;
    local ONSVehicle V;

    if (ONSWeaponPawn(Pawn) != None)
        Gun = ONSWeaponPawn(Pawn).Gun;
    else
    {
        V = ONSVehicle(Pawn);
        if (V != None && V.ActiveWeapon < V.Weapons.Length)
            Gun = V.Weapons[V.ActiveWeapon];
    }

    if (Gun != None && Gun.bCorrectAim && Gun.WeaponFireLocation == projStart)
        return Gun;
    return None;
}

// Aim along the crosshair, with no auto-aim applied
function rotator CrosshairAim(vector projStart, bool bSkipProjectiles)
{
    local ONSWeapon Gun;

    // The gun's own aim (CurrentAim) has been through several truncating
    // rotator/vector conversions natively, so it fires down-left of the
    // crosshair. Aim straight at the point the crosshair trace hit instead.
    Gun = AimingVehicleGun(projStart);
    if (Gun != None)
        return AimRotator(Gun.CurrentHitLocation - projStart);

    if (bBehindView)
    {
        if (Vehicle(Pawn) != None || bDisableEnhanced3P)
            return Pawn.Rotation;

        // Core fire skips projectiles for a stable stream; the beam does NOT, so it
        // can aim at (and combo) a core under the crosshair.
        return Adjust3pAim(projStart, bSkipProjectiles);
    }

    // ONSWeapon.AdjustAim keeps its own aim only when handed the raw rotation
    if (ONSVehicle(Pawn) != None || ONSWeaponPawn(Pawn) != None)
        return Rotation;

    return AlignToView(Rotation);
}

// override adjust aim to fix 3p view aim
function rotator AdjustAim(FireProperties FiredAmmunition, vector projStart, int aimerror)
{
    local vector FireDir, AimSpot, HitNormal, HitLocation, OldAim, AimOffset;
    local actor BestTarget;
    local float bestAim, bestDist, projspeed;
    local actor HitActor;
    local bool bNoZAdjust, bLeading;
    local rotator AimRot;

    FireDir = vector(AlignToView(Rotation));
    if ( FiredAmmunition.bInstantHit )
        HitActor = Trace(HitLocation, HitNormal, projStart + 10000 * FireDir, projStart, true);
    else
        HitActor = Trace(HitLocation, HitNormal, projStart + 4000 * FireDir, projStart, true);
    if ( (HitActor != None) && HitActor.bProjTarget )
    {
        BestTarget = HitActor;
        bNoZAdjust = true;
        OldAim = HitLocation;
        BestDist = VSize(BestTarget.Location - Pawn.Location);
    }
    else
    {
        // adjust aim based on FOV
        bestAim = 0.90;
        if ( (Level.NetMode == NM_Standalone) && bAimingHelp )
        {
            bestAim = 0.93;
            if ( FiredAmmunition.bInstantHit )
                bestAim = 0.97;
            if ( FOVAngle < DefaultFOV - 8 )
                bestAim = 0.99;
        }
        else if ( FiredAmmunition.bInstantHit )
                bestAim = 1.0;
        // PickTarget is native and needs Level.Game, which is None on a pure client.
        // The shield gun fire Timer runs AdjustAim locally, so calling PickTarget there
        // spams "PickTarget called with no Level/Game" warnings. Guard it: on the client
        // BestTarget stays None and we fall through to the normal 3p / return path.
        if ( Level.Game != None )
            BestTarget = PickTarget(bestAim, bestDist, FireDir, projStart, FiredAmmunition.MaxRange);
        if ( BestTarget == None )
        {
            // snarf
            // fix for locked rotation in 3p view
            return CrosshairAim(projStart, !FiredAmmunition.bInstantHit);
        }
        OldAim = projStart + FireDir * bestDist;
    }
	InstantWarnTarget(BestTarget,FiredAmmunition,FireDir);
	ShotTarget = Pawn(BestTarget);

    // In 3p, always track the crosshair via Adjust3pAim, in every netmode. Previously this
    // only happened online (or with aim help off): offline standalone with bAimingHelp fell
    // through to the aim-assist/target-leading code below, which nudges projectile aim toward
    // the target center/feet. That made offline projectiles land lower than online (online
    // aims true along the crosshair ray). Aiming here keeps offline and online identical.
    // Hitscan already matched because a bProjTarget hit sets bNoZAdjust, so the assist path
    // barely moves it - this mainly affects projectiles.
    // With enhanced 3p disabled, fall through to the stock engine logic below instead.
    if (bBehindView && !bDisableEnhanced3P)
        return CrosshairAim(projStart, !FiredAmmunition.bInstantHit);

    if ( !bAimingHelp || (Level.NetMode != NM_Standalone) )
        return CrosshairAim(projStart, !FiredAmmunition.bInstantHit);

    // aim at target - help with leading also
    if ( !FiredAmmunition.bInstantHit )
    {
        projspeed = FiredAmmunition.ProjectileClass.default.speed;
        BestDist = vsize(BestTarget.Location + BestTarget.Velocity * FMin(1, 0.02 + BestDist/projSpeed) - projStart);
        bLeading = true;
        FireDir = BestTarget.Location + BestTarget.Velocity * FMin(1, 0.02 + BestDist/projSpeed) - projStart;
        AimSpot = projStart + bestDist * Normal(FireDir);
        // if splash damage weapon, try aiming at feet - trace down to find floor
        if ( FiredAmmunition.bTrySplash
            && ((BestTarget.Velocity != vect(0,0,0)) || (BestDist > 1500)) )
        {
            HitActor = Trace(HitLocation, HitNormal, AimSpot - BestTarget.CollisionHeight * vect(0,0,2), AimSpot, false);
            if ( (HitActor != None)
                && FastTrace(HitLocation + vect(0,0,4),projstart) )
                return rotator(HitLocation + vect(0,0,6) - projStart);
        }
    }
    else
    {
        FireDir = BestTarget.Location - projStart;
        AimSpot = projStart + bestDist * Normal(FireDir);
    }
    AimOffset = AimSpot - OldAim;

    // adjust Z of shooter if necessary
    if ( bNoZAdjust || (bLeading && (Abs(AimOffset.Z) < BestTarget.CollisionHeight)) )
        AimSpot.Z = OldAim.Z;
    else if ( AimOffset.Z < 0 )
        AimSpot.Z = BestTarget.Location.Z + 0.4 * BestTarget.CollisionHeight;
    else
        AimSpot.Z = BestTarget.Location.Z - 0.7 * BestTarget.CollisionHeight;

    if ( !bLeading )
    {
        // if not leading, add slight random error ( significant at long distances )
        if ( !bNoZAdjust )
        {
            AimRot = rotator(AimSpot - projStart);
            if ( FOVAngle < DefaultFOV - 8 )
                AimRot.Yaw = AimRot.Yaw + 200 - Rand(400);
            else
                AimRot.Yaw = AimRot.Yaw + 375 - Rand(750);
            return AimRot;
        }
    }
    else if ( !FastTrace(projStart + 0.9 * bestDist * Normal(FireDir), projStart) )
    {
        FireDir = BestTarget.Location - projStart;
        AimSpot = projStart + bestDist * Normal(FireDir);
    }

    return rotator(AimSpot - projStart);
}

function ClientSetBehindView(bool B)
{
    super.ClientSetBehindView(B);

    bDisableEnhanced3P = Settings != None && Settings.bDisableEnhanced3P;

    if (UTComp_xPawn(Pawn) != None)
    {
    	UTComp_xPawn(Pawn).bBehindViewActive = B;
        ServerSetBehindView(
            B,
            UTComp_xPawn(Pawn).TPCamDistance,
            UTComp_xPawn(Pawn).TPCamWorldOffset.X,
            UTComp_xPawn(Pawn).TPCamWorldOffset.Y,
            UTComp_xPawn(Pawn).TPCamWorldOffset.Z,
            bDisableEnhanced3P);
    }
}

// aim will be messed up online if server doesn't know players 3p view
function ServerSetBehindView(bool bBehind, float d, float x, float y, float z, bool bDisableEnhanced)
{
    local UTComp_xPawn p;

    // AdjustAim's 3p branch is gated on bBehindView, and the server only learns the
    // client's view state through this RPC (the toggle execs set bBehindView client-side
    // only). Without mirroring it here the server takes the eye-aim branch while the client
    // used Adjust3pAim, so the authoritative shot misses what the crosshair covers online.
    bBehindView = bBehind;
    bDisableEnhanced3P = bDisableEnhanced;

    p = UTComp_xPawn(Pawn);
    if (p != None)
    {
        // Mirror the pawn's 3p flag on the server too. Pawn.PointOfView() returns
        // bBehindViewActive, and the enhanced-netcode fire paths (rocket/flak primary, shock
        // beam, sniper - anything with a bUseReplicatedInfo/SavedRot branch) only recompute the
        // 3p crosshair aim via AdjustAim when PointOfView() is true; otherwise they fire along
        // the client's raw view rotation (SavedRot), which ignores the cam-Y crosshair parallax
        // and sends the shot the wrong way online. The flag is only ever set by the client's
        // ClientSetBehindView, so without this the server pawn stays false and those weapons
        // miss the crosshair at a non-zero cam Y (weapons without that branch - shock core,
        // link, rocket secondary - were unaffected, which matches what's seen in game).
        p.bBehindViewActive = bBehind;
        p.TPCamDistance = d;
        P.TPCamWorldOffset.X = X;
        P.TPCamWorldOffset.Y = Y;
        P.TPCamWorldOffset.Z = Z;
    }
}

// Client-only: push our current 3p camera offset to the server whenever it changes, so the
// server's Adjust3pAim matches our view. SpecialCalcBehindView keeps Pawn.TPCamWorldOffset in
// sync with the live Settings each frame, so reading it here covers menu edits, config-loaded
// settings, and respawns alike - none of which reliably route through a menu event. Throttled
// so a slider drag sends at most a few times a second instead of every frame.
function MaybeSendCamOffsetToServer()
{
    local UTComp_xPawn p;
    local vector camOffset;
    local float camDist;

    p = UTComp_xPawn(Pawn);
    if (p == None)
        return;

    // Read the stable user setting, NOT Pawn.TPCamWorldOffset: SpecialCalcBehindView's
    // "camera too far" fallback transiently overwrites the pawn value with the default offset
    // for a frame, and shipping that default to the server makes its 3p aim jump -> stray
    // wrong-direction projectiles. Settings holds what the player actually configured.
    if (p.Settings != None)
    {
        camOffset = p.Settings.TPCamWorldOffset;
        camDist = p.Settings.TPCamDistance;
    }
    else
    {
        camOffset = p.TPCamWorldOffset;
        camDist = p.TPCamDistance;
    }

    bDisableEnhanced3P = Settings != None && Settings.bDisableEnhanced3P;

    if (camOffset == LastSentCamOffset && camDist == LastSentCamDist
        && bDisableEnhanced3P == LastSentDisableEnhanced3P)
        return;
    if (Level.TimeSeconds - LastCamSendTime < 0.2)
        return;

    LastSentCamOffset = camOffset;
    LastSentCamDist = camDist;
    LastSentDisableEnhanced3P = bDisableEnhanced3P;
    LastCamSendTime = Level.TimeSeconds;

    ServerSetBehindView(
        bBehindView,
        camDist,
        camOffset.X,
        camOffset.Y,
        camOffset.Z,
        bDisableEnhanced3P);
}

// LEAVE-LOGOUT: LeaveGameNow() parks the controller here until the engine frees
// it (up to 5 seconds). Calls the client sent before it got ClientLeaveAck
// would otherwise respawn it, rejoin or switch teams, or chat, vote or ready up
// with no PRI. Kept at the end of the class because ignores only accepts
// functions the compiler has already seen.
state LeftGame
{
ignores Timer, ServerReStartPlayer, BecomeActivePlayer, BecomeSpectator, ServerSpectate, ServerChangeTeam,
    ServerSay, ServerTeamSay, Ready, NotReady, CallVote, BroadcastVote, BroadcastReady;
}

defaultproperties
{
     UTCompMenuClass="WSUTComp.UTComp_Menu_OpenedMenu"
     UTCompVotingMenuClass="WSUTComp.UTComp_Menu_VoteInProgress"
     redmessagecolor=(B=64,G=64,R=255,A=255)
     greenmessagecolor=(B=128,G=255,R=128,A=255)
     bluemessagecolor=(B=255,G=192,R=64,A=255)
     yellowmessagecolor=(G=255,R=255,A=255)
     graymessagecolor=(B=155,G=155,R=255)

     WepStatNames(0)="Combo"
     WepStatNames(1)="I-Gib"
     WepStatNames(2)="AVRIL"
     WepStatNames(3)="Grenades"
     WepStatNames(4)="Spider"
     WepStatNames(5)="Sniper"
     WepStatNames(6)="Rockets"
     WepStatNames(7)="Flak"
     WepStatNames(8)="Mini"
     WepStatNames(9)="Link"
     WepStatNames(10)="Shock"
     WepStatNames(11)="Bio"
     WepStatNames(12)="Assault"
     WepStatNames(13)="Shield"
     WepStatNames(14)="Crush"
     WepStatDamTypesAlt(6)=Class'XWeapons.DamTypeRocketHoming'
     WepStatDamTypesAlt(7)=Class'XWeapons.DamTypeFlakShell'
     WepStatDamTypesAlt(8)=Class'XWeapons.DamTypeMinigunAlt'
     WepStatDamTypesAlt(9)=Class'XWeapons.DamTypeLinkShaft'
     WepStatDamTypesAlt(10)=Class'XWeapons.DamTypeShockBall'
     WepStatDamTypesAlt(12)=Class'XWeapons.DamTypeAssaultGrenade'
     WepStatDamTypesPrim(0)=Class'XWeapons.DamTypeShockCombo'
     WepStatDamTypesPrim(1)=Class'XWeapons.DamTypeSuperShockBeam'
     WepStatDamTypesPrim(2)=Class'Onslaught.DamTypeONSAVRiLRocket'
     WepStatDamTypesPrim(3)=Class'Onslaught.DamTypeONSGrenade'
     WepStatDamTypesPrim(4)=Class'Onslaught.DamTypeONSMine'
     WepStatDamTypesPrim(5)=Class'XWeapons.DamTypeSniperShot'
     WepStatDamTypesPrim(6)=Class'XWeapons.DamTypeRocket'
     WepStatDamTypesPrim(7)=Class'XWeapons.DamTypeFlakChunk'
     WepStatDamTypesPrim(8)=Class'XWeapons.DamTypeMinigunBullet'
     WepStatDamTypesPrim(9)=Class'XWeapons.DamTypeLinkPlasma'
     WepStatDamTypesPrim(10)=Class'XWeapons.DamTypeShockBeam'
     WepStatDamTypesPrim(11)=Class'XWeapons.DamTypeBioGlob'
     WepStatDamTypesPrim(12)=Class'XWeapons.DamTypeAssaultBullet'
     WepStatDamTypesPrim(13)=Class'XWeapons.DamTypeShieldImpact'
     WepStatDamTypesPrim(14)=Class'Engine.Crushed'
     CustomWepTypes(0)=(WepName="Manta",damtype[0]="Onslaught.DamTypeHoverBikePancake",damtype[1]="Onslaught.DamTypeHoverBikeHeadshot",damtype[2]="Onslaught.DamTypeHoverBikePlasma")
     CustomWepTypes(1)=(WepName="Raptor",damtype[0]="Onslaught.DamTypeAttackCraftPancake",damtype[1]="Onslaught.DamTypeAttackCraftRoadkill",damtype[2]="Onslaught.DamTypeAttackCraftMissle",damtype[3]="Onslaught.DamTypeAttackCraftPlasma")
     CustomWepTypes(2)=(WepName="HBender",damtype[0]="Onslaught.DamTypePRVPancake",damtype[1]="Onslaught.DamTypePRVRoadkill",damtype[2]="Onslaught.DamTypePRVCombo",damtype[3]="Onslaught.DamTypePRVLaser",damtype[4]="Onslaught.DamTypeChargingBeam",damtype[5]="Onslaught.DamTypeSkyMine")
     CustomWepTypes(3)=(WepName="Scorpion",damtype[0]="Onslaught.DamTypeRVPancake",damtype[1]="Onslaught.DamTypeRVRoadkill",damtype[2]="Onslaught.DamTypeONSRVBlade",damtype[3]="Onslaught.DamTypeONSWeb")
     CustomWepTypes(4)=(WepName="Goliath",damtype[0]="Onslaught.DamTypeTankPancake",damtype[1]="Onslaught.DamTypeTankRoadkill",damtype[2]="Onslaught.DamTypeTankShell")
     CustomWepTypes(5)=(WepName="Leviath",damtype[0]="OnslaughtFull.DamTypeMASCannon",damtype[1]="OnslaughtFull.DamTypeMASPlasma",damtype[2]="OnslaughtFull.DamTypeMASRoadKill",damtype[3]="OnslaughtFull.DamTypeMASPanCake")
     CustomWepTypes(6)=(WepName="Fighter",damtype[0]="UT2k4AssaultFull.DamTypeSpaceFighterLaser",damtype[1]="UT2k4AssaultFull.DamTypeSpaceFighterLaser_Skaarj",damtype[2]="UT2k4AssaultFull.DamTypeSpaceFighterMissile",damtype[3]="UT2k4AssaultFull.DamTypeSpaceFighterMissileSkaarj")
     CustomWepTypes(7)=(WepName="IonTank",damtype[0]="OnslaughtFull.DamTypeIonTankBlast",damtype[1]="UT2k4AssaultFull.DamTypeIonCannonBlast")
     CustomWepTypes(8)=(WepName="SuperWep",damtype[0]="XWeapons.DamTypeRedeemer",DamType[1]="XWeapons.DamTypeIonBlast")
     CustomWepTypes(9)=(WepName="Paladin",damtype[0]="OnslaughtBP.DamTypeShockTankProximityExplosion",DamType[1]="OnslaughtBP.DamTypeShockTankShockBall")
     CustomWepTypes(10)=(WepName="Cicada",damtype[0]="OnslaughtBP.DamTypeONSCicadaRocket",DamType[1]="OnslaughtBP.DamTypeONSCicadaLaser")
     CustomWepTypes(11)=(WepName="SPMA",damtype[0]="OnslaughtBP.DamTypeArtilleryShell")
     CustomWepTypes(12)=(WepName="XxxX ESR",damtype[0]="XxxXESRInstaGib",damtype[1]="XxxXESRHeadshot")

     LastWeaponEffectSent=-1

     DefaultEnemySound=sound'Sounds.HitSound'
     DefaultFriendlySound=sound'Sounds.HitSoundFriendly'
     HeadshotSound=Sound'Sounds.headshotted'

     PreferredExitPoint=-1
     bDidWhitelistCheck=False

    MaxSavedMoves=750
    // MOVE-TRIM
    bTrimSavedMoves=true
    // MOVE-MERGE
    bMergeMoves=true
    SavedMovesWarningInterval=5.0
    LastSavedMovesWarning=0     
    TauntCount=0

	VoiceChatCodec="CODEC_96WB"
}

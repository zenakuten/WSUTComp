
class NewNet_ShockRifle extends UTComp_ShockRifle
	HideDropDown
	CacheExempt;

var TimeStamp_Pawn T;
var MutUTComp M;
var float LastDT;

// A NewNet shot the server's refire timer is holding back, see ServerStartFire
var bool bNewNetDelayed;
var byte DelayedMode;
var float DelayStamp;

struct ReplicatedRotator
{
    var int Yaw;
    var int Pitch;
};

struct ReplicatedVector
{
    var float X;
    var float Y;
    var float Z;
};

replication
{
    reliable if( Role<ROLE_Authority )
        NewNet_ServerStartFire;
    unreliable if(bDemoRecording)
        SpawnBeamEffect;
}

function DisableNet()
{
    NewNet_ShockBeamFire(FireMode[0]).bUseEnhancedNetCode = false;
    NewNet_ShockBeamFire(FireMode[0]).PingDT = 0.00;
    ClearClientAim();
}

// Forgets the aim and position a client sent for a shot that hasn't fired
function ClearClientAim()
{
    bNewNetDelayed = false;
    NewNet_ShockBeamFire(FireMode[0]).bUseReplicatedInfo = false;
    NewNet_ShockBeamFire(FireMode[0]).bUseReplicatedRot = false;
    NewNet_ShockBeamFire(FireMode[0]).bPredictedCombo = false; // COMBO-BLAST
}

// A weapon that changes hands must not fire its new owner's first shot from what
// the last owner's client sent
simulated function BringUp(optional Weapon PrevWeapon)
{
    if(Role == ROLE_Authority)
        ClearClientAim();
    Super.BringUp(PrevWeapon);
}

// The engine starts a held-back shot through here (AWeapon::TickAuthoritative) once
// the refire timer allows. A NewNet shot keeps what its client sent, and its rewind
// grows by the time it waited, so it still goes back to when the client fired.
function ServerStartFire(byte Mode)
{
    Super.ServerStartFire(Mode);

    if(bNewNetDelayed && Mode == DelayedMode && !FireMode[Mode].bServerDelayStartFire)
    {
        bNewNetDelayed = false;
        NewNet_ShockBeamFire(FireMode[Mode]).PingDT += M.ClientTimeStamp - DelayStamp;
    }
}

//// client only ////
simulated event ClientStartFire(int Mode)
{
    if(Level.NetMode!=NM_Client || !BS_xPlayer(Level.GetLocalPlayerController()).UseNewNet() || NewNet_ShockBeamFire(FireMode[Mode]) == None)
        super.ClientStartFire(mode);
    else
        NewNet_ClientStartFire(mode);
}

simulated event NewNet_ClientStartFire(int Mode)
{
    local NewNet_ShockBeamFire BF;

    if ( Pawn(Owner).Controller.IsInState('GameEnded') || Pawn(Owner).Controller.IsInState('RoundEnded') )
        return;
    if (Role < ROLE_Authority)
    {
        if (AltReadyToFire(Mode) && StartFire(Mode))
        {
            // QUEUED-SHOT: still not ready after StartFire means it took the other mode's later
            // NextFireTime (both modes are exclusive), e.g. the beam pressed or held through a
            // ball's refire. ModeTick fires it then, and PlayFiring sends it at that moment
            // with the aim it fires along. Sending it now instead (the old
            // NewNet_OldServerStartFire) left the server to aim it, and every held shot after.
            BF = NewNet_ShockBeamFire(FireMode[Mode]);
            BF.bQueuedShot = !ReadyToFire(Mode);
            if(!BF.bQueuedShot)
                NewNet_SendStartFire(Mode);
        }
    }
    else
    {
        StartFire(Mode);
    }
}

// Client: draws the shot's beam now and sends it to the server with its aim, eye position,
// clock stamp and hit belief. Called when the shot starts, or by PlayFiring for a queued one.
simulated function NewNet_SendStartFire(int Mode)
{
    local ReplicatedRotator R;
    local ReplicatedVector V;
    local vector Start;
    local byte stamp;
    local bool b;
    local actor A;
    local vector HN,HL;
    local BS_xPlayer bsp;
    local NewNet_ShockBeamFire BF;

    // Aligned to the angle the camera is drawn at (see BS_xPlayer.AlignToView)
    R.Pitch = class'BS_xPlayer'.static.AlignAngle(Pawn(Owner).Controller.Rotation.Pitch);
    R.Yaw = class'BS_xPlayer'.static.AlignAngle(Pawn(Owner).Controller.Rotation.Yaw);
    STart=Pawn(Owner).Location + Pawn(Owner).EyePosition();

    V.X = Start.X;
    V.Y = Start.Y;
    V.Z = Start.Z;

    if(T==None)
        foreach DynamicActors(class'TimeStamp_Pawn', T)
             break;
    Stamp = T.TimeStamp;

    BF = NewNet_ShockBeamFire(FireMode[Mode]);
    BF.bPredictedCombo = false; // COMBO-BLAST: DoClientTrace sets it
    BF.DoInstantFireEffect();

    // Believed-hit trace must follow the ACTUAL shot. In 3p the beam fires along the
    // crosshair aim (Adjust3pAim), not the raw view rotation - the latter runs offset
    // by the cam-Y camera offset and misses the enemy the beam hit, so b stays false and
    // the server's reverse-fix un-hits a legitimate hit online. Trace the 3p aim instead.
    bsp = BS_xPlayer(Pawn(Owner).Controller);
    if(bsp != None && bsp.bBehindView)
        A = Trace(HN,HL,Start+Vector(bsp.Adjust3pAim(Start))*40000.0,Start,true);
    else
        A = Trace(HN,HL,Start+Vector(class'BS_xPlayer'.static.AlignToView(Pawn(Owner).Controller.Rotation))*40000.0,Start,true);
    if(A!=None && (A.IsA('xPawn') || A.IsA('Vehicle')))
    {
            b=true;
    }

    NewNet_ServerStartFire(Mode, stamp, T.DT, R, V,b,A, BF.bPredictedCombo);
}

simulated function bool AltReadyToFire(int Mode)
{
    local int alt;
    local float f;

    //There is a very slight descynchronization error on the server
    // with weapons due to differing deltatimes which accrues to a pretty big
    // error if people just hold down the button...
    // This will never cause the weapon to actually fire slower
    return ReadyToFire(Mode);
    f = 0.015;

    if(!ReadyToFire(Mode))
        return false;

    if ( Mode == 0 )
        alt = 1;
    else
        alt = 0;

    if ( ((FireMode[alt] != FireMode[Mode]) && FireMode[alt].bModeExclusive && FireMode[alt].bIsFiring)
		|| !FireMode[Mode].AllowFire()
		|| (FireMode[Mode].NextFireTime > Level.TimeSeconds + FireMode[Mode].PreFireTime - f) )
    {
        return false;
    }

	return true;
}

simulated function WeaponTick(float deltatime)
{
   lastDT = deltatime;
}

//// client & server ////
simulated function bool StartFire(int Mode)
{
    local int alt;
    if ( bWaitForCombo && (Bot(Instigator.Controller) != None) )
	{
		if ( (ComboTarget == None) || ComboTarget.bDeleteMe )
			bWaitForCombo = false;
		else
			return false;
	}

    if (!ReadyToFire(Mode))
        return false;

    if (Mode == 0)
        alt = 1;
    else
        alt = 0;

    FireMode[Mode].bIsFiring = true;

    FireMode[Mode].NextFireTime = Level.TimeSeconds-LastDT*0.5 + FireMode[Mode].PreFireTime;

    if (FireMode[alt].bModeExclusive)
    {
        // prevents rapidly alternating fire modes
        FireMode[Mode].NextFireTime = FMax(FireMode[Mode].NextFireTime, FireMode[alt].NextFireTime);
    }

    if (Instigator.IsLocallyControlled())
    {
        if (FireMode[Mode].PreFireTime > 0.0 || FireMode[Mode].bFireOnRelease)
        {
            FireMode[Mode].PlayPreFire();
        }
        FireMode[Mode].FireCount = 0;
    }

    return true;
}


// bPredictedCombo (COMBO-BLAST): the client already showed this shot's combo blast on its own ball
function NewNet_ServerStartFire(byte Mode, byte ClientTimeStamp, float DT, ReplicatedRotator R, ReplicatedVector V, bool bBelievesHit, actor A, bool bPredictedCombo)
{
	if ( (Instigator != None) && (Instigator.Weapon != self) )
	{
		if ( Instigator.Weapon == None )
			Instigator.ServerChangedWeapon(None,self);
		else
			Instigator.Weapon.SynchronizeWeapon(self);
		return;
	}

	if(M==None)
        foreach DynamicActors(class'MutUTComp', M)
	        break;

    NewNet_ShockBeamFire(FireMode[Mode]).PingDT = M.ClientTimeStamp - M.GetStamp(ClientTimeStamp)-DT + 0.5*M.AverDT;
    NewNet_ShockBeamFire(FireMode[Mode]).bUseEnhancedNetCode = true;
    NewNet_ShockBeamFire(FireMode[Mode]).AverDT = M.AverDT;

    if(bBelievesHit)
    {
        NewNet_ShockBeamFire(FireMode[Mode]).bBelievesHit=true;
        NewNet_ShockBeamFire(FireMode[Mode]).BelievedHitActor=A;
    }
    else
    {
        NewNet_ShockBeamFire(FireMode[Mode]).bBelievesHit=false;
    }
    NewNet_ShockBeamFire(FireMode[Mode]).bFirstGo=true;

    // Saved before the refire test, so a shot the server holds back keeps them too.
    // The aim is always the client's; its eye position only when it is believable.
    bNewNetDelayed = false;
    NewNet_ShockBeamFire(FireMode[Mode]).SavedVec.X = V.X;
    NewNet_ShockBeamFire(FireMode[Mode]).SavedVec.Y = V.Y;
    NewNet_ShockBeamFire(FireMode[Mode]).SavedVec.Z = V.Z;
    NewNet_ShockBeamFire(FireMode[Mode]).SavedRot.Yaw = R.Yaw;
    NewNet_ShockBeamFire(FireMode[Mode]).SavedRot.Pitch = R.Pitch;
    NewNet_ShockBeamFire(FireMode[Mode]).bUseReplicatedInfo=M.IsReasonableFireStart(Pawn(Owner), NewNet_ShockBeamFire(FireMode[Mode]).SavedVec, NewNet_ShockBeamFire(FireMode[Mode]).PingDT);
    NewNet_ShockBeamFire(FireMode[Mode]).bUseReplicatedRot=true;
    NewNet_ShockBeamFire(FireMode[Mode]).bPredictedCombo = bPredictedCombo; // COMBO-BLAST

    if ( (FireMode[Mode].NextFireTime <= Level.TimeSeconds + FireMode[Mode].PreFireTime)
		&& StartFire(Mode) )
    {
        FireMode[Mode].ServerStartFireTime = Level.TimeSeconds;
        FireMode[Mode].bServerDelayStartFire = false;
    }
    else if ( FireMode[Mode].AllowFire() )
    {
        FireMode[Mode].bServerDelayStartFire = true;
        bNewNetDelayed = true;
        DelayedMode = Mode;
        DelayStamp = M.ClientTimeStamp;
	}
	else
	{
		ClearClientAim();
		ClientForceAmmoUpdate(Mode, AmmoAmount(Mode));
	}
}


simulated function SpawnBeamEffect(vector HitLocation, vector HitNormal, vector Start, rotator Dir, int reflectnum)
{
    local ShockBeamEffect Beam;
   local int TeamNum;

    TeamNum=255;
    if(Instigator != None && Instigator.Controller != None)
        TeamNum = class'TeamColorManager'.static.GetTeamNum(Instigator.Controller,Level);
        
    if(bClientDemoNetFunc)
    {
        Start.Z = Start.Z - 64.0;
    }
    Beam = Spawn(class'NewNet_Client_ShockBeamEffect',,, Start, Dir);
   if(Beam != None && TeamColorShockBeamEffect(Beam) != None)
        TeamColorShockBeamEffect(Beam).TeamNum = TeamNum;

    if (ReflectNum != 0) Beam.Instigator = None; // prevents client side repositioning of beam start
       Beam.AimAt(HitLocation, HitNormal);
}


DefaultProperties
{
    FireModeClass(0)=class'NewNet_ShockBeamFire'
    FireModeClass(1)=class'NewNet_ShockProjFire'
    PickupClass=Class'NewNet_ShockRiflePickup'
}

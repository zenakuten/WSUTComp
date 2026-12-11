
class NewNet_LinkGun extends UTComp_LinkGun
	HideDropDown
	CacheExempt;

// LINK-AIM: the eye position a client sends with each link beam hit
struct ReplicatedVector
{
    var float X;
    var float Y;
    var float Z;
};

var TimeStamp_Pawn T;
var MutUTComp M;

const MAX_PROJECTILE_FUDGE = 0.075;

var int CurIndex;

// LINK-AIM: client only, set when the beam starts. The client sends every hit of this
// beam with its own aim (NewNet_SendBeamHit), and told the server so.
var bool bSendBeamHits;

replication
{
    reliable if( Role<ROLE_Authority )
        NewNet_ServerStartFire, NewNet_ServerBeamHit; // LINK-AIM: NewNet_ServerBeamHit
 /*   unreliable if(Role == Role_Authority)
        DispatchClientEffect;   */
    unreliable if(Role == Role_Authority && bNetOwner)
        CurIndex;
}

function DisableNet()
{
    NewNet_LinkAltFire(FireMode[0]).bUseEnhancedNetCode = false;
    NewNet_LinkAltFire(FireMode[0]).PingDT = 0.00;
    NewNet_LinkFire(FireMode[1]).bUseEnhancedNetCode = false;
    NewNet_LinkFire(FireMode[1]).PingDT = 0.00;
    NewNet_LinkFire(FireMode[1]).bClientBeamHits = false; // LINK-AIM
}

// LINK-AIM: a weapon that changes hands must not wait for hits from the last owner's client
simulated function BringUp(optional Weapon PrevWeapon)
{
    if(Role == ROLE_Authority)
        NewNet_LinkFire(FireMode[1]).bClientBeamHits = false;
    Super.BringUp(PrevWeapon);
}

//// client only ////
simulated event ClientStartFire(int Mode)
{
    if(Level.NetMode!=NM_Client || !BS_xPlayer(Level.GetLocalPlayerController()).UseNewNet())
    {
        if(Mode == 1)
            bSendBeamHits = false; // LINK-AIM
        super.ClientStartFire(mode);
    }
    else
        NewNet_ClientStartFire(mode);
}

simulated event NewNet_ClientStartFire(int Mode)
{
    if ( Pawn(Owner).Controller.IsInState('GameEnded') || Pawn(Owner).Controller.IsInState('RoundEnded') )
        return;
    if (Role < ROLE_Authority)
    {
        if (StartFire(Mode))
        {
            if(T==None)
                foreach DynamicActors(class'TimeStamp_Pawn', T)
                     break;

            // LINK-AIM: the beam sends its own hits when the server asks for them
            if(Mode == 1)
                bSendBeamHits = BS_xPlayer(Level.GetLocalPlayerController()).RepInfo != None
                    && BS_xPlayer(Level.GetLocalPlayerController()).RepInfo.bClientLinkBeamHits;

            NewNet_ServerStartFire(mode, T.TimeStamp, T.DT, Mode == 1 && bSendBeamHits);
        }
    }
    else
    {
        StartFire(Mode);
    }
}

// LINK-AIM: client, called by NewNet_LinkFire.PlayFiring on each beam hit. Sends the
// hit with the aim and eye position this client has now and its clock stamp.
simulated function NewNet_SendBeamHit()
{
    local vector Start, X, HL, HN;
    local ReplicatedVector V;
    local Controller C;
    local BS_xPlayer BSP;
    local Actor A;
    local bool bCheckHit;

    C = Pawn(Owner).Controller;
    Start = Pawn(Owner).Location + Pawn(Owner).EyePosition();
    V.X = Start.X;
    V.Y = Start.Y;
    V.Z = Start.Z;

    if(T==None)
        foreach DynamicActors(class'TimeStamp_Pawn', T)
             break;

    // Hit Mismatch Sound: also send the pawn or vehicle this client's own trace along the
    // beam hits (None for a miss), for the server to compare (NewNet_LinkFire.ClientBeamHit).
    // Traced as the server does: from the eye plus the collision radius, along the aim.
    BSP = BS_xPlayer(C);
    if(BSP != None && BSP.Settings != None && BSP.Settings.bHitMismatchSound)
    {
        bCheckHit = true;
        if(BSP.bBehindView)
            X = Vector(BSP.Adjust3pAim(Start));
        else
            X = Vector(class'BS_xPlayer'.static.AlignToView(C.Rotation));
        Start += X * Pawn(Owner).CollisionRadius;
        A = Trace(HL, HN, Start + (NewNet_LinkFire(FireMode[1]).default.TraceRange + Links*250) * X, Start, true);
        if(A != None && !(A.IsA('xPawn') || A.IsA('Vehicle')))
            A = None;
    }

    // Aligned to the angle the camera is drawn at (see BS_xPlayer.AlignToView);
    // yaw in the low 16 bits, pitch in the high 16
    NewNet_ServerBeamHit(T.TimeStamp, T.DT,
        (class'BS_xPlayer'.static.AlignAngle(C.Rotation.Yaw) & 65535)
        | (class'BS_xPlayer'.static.AlignAngle(C.Rotation.Pitch) << 16), V, bCheckHit, A);
}

// bClientHits (LINK-AIM): the client will send each beam hit itself (NewNet_ServerBeamHit)
function NewNet_ServerStartFire(byte Mode, byte ClientTimeStamp, float DT, optional bool bClientHits)
{
    local NewNet_LinkFire LF;

    if(M==None)
        foreach DynamicActors(class'MutUTComp', M)
	        break;

    if(NewNet_LinkAltFire(FireMode[Mode])!=None)
    {
        NewNet_LinkAltFire(FireMode[Mode]).PingDT = FMin(M.ClientTimeStamp - M.GetStamp(ClientTimeStamp)-DT + 0.5*M.AverDT, MAX_PROJECTILE_FUDGE);
        NewNet_LinkAltFire(FireMode[Mode]).bUseEnhancedNetCode = true;
    }
    else
    {
        LF = NewNet_LinkFire(FireMode[Mode]);
        if(LF != None)
        {
            LF.PingDT = M.ClientTimeStamp - M.GetStamp(ClientTimeStamp)-DT + 0.5*M.AverDT;
            LF.bUseEnhancedNetCode = true;
            // LINK-AIM: each press starts a new count of hits
            LF.bClientBeamHits = bClientHits && M.bClientLinkBeamHits;
            LF.ServerHits = 0;
            LF.AcceptedHits = 0;
        }
    }

    ServerStartFire(Mode);
}

// LINK-AIM: one link beam hit, sent by its client with the aim and eye position it had
// and its clock stamp. The server rewinds by this hit's own lag and traces along that aim.
// bCheckHit/HitActor: Hit Mismatch Sound, what the client's own trace hit (see NewNet_SendBeamHit)
function NewNet_ServerBeamHit(byte ClientTimeStamp, float DT, int Aim, ReplicatedVector V, optional bool bCheckHit, optional Actor HitActor)
{
    local NewNet_LinkFire LF;
    local rotator R;
    local vector Start;

    LF = NewNet_LinkFire(FireMode[1]);
    if(LF == None || !LF.bClientBeamHits || M == None || Instigator == None || Instigator.Weapon != self
        || !(LF.bIsFiring || LF.bServerDelayStartFire) || !LF.TakeBeamToken())
        return;

    R.Yaw = Aim & 65535;
    R.Pitch = Aim >>> 16;
    Start.X = V.X;
    Start.Y = V.Y;
    Start.Z = V.Z;
    // EXACT-STAMP: traced right here, before this tick's clock step, so no half-tick guess
    LF.ClientBeamHit(M.ClientTimeStamp - M.GetStamp(ClientTimeStamp) - DT, R, Start, bCheckHit, HitActor);
}


simulated function DispatchClientEffect(Vector V, rotator R)
{
    if(Level.NetMode != NM_Client)
        return;
    Spawn(class'LinkProjectile',,,V,R);
}

DefaultProperties
{
    FireModeClass(0)=class'NewNet_LinkAltFire'
    FireModeClass(1)=class'NewNet_LinkFire'
    PickupClass=Class'NewNet_LinkGunPickup'
}

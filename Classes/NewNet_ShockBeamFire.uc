
class NewNet_ShockBeamFire extends UTComp_ShockBeamFire;

var bool bUseReplicatedInfo; // fire from the eye position the client sent (savedVec)
var bool bUseReplicatedRot;  // fire along the aim the client sent (savedRot)
var rotator savedRot;
var vector savedVec;

var float PingDT;
// EXACT-STAMP: server, the clock when NewNet_ServerStartFire measured PingDT, added once in DoTrace
var float StampTakenAt;
var bool bStampPending;
var bool bSkipNextEffect;
var bool bUseEnhancedNetCode;
var bool bBelievesHit;
var Actor BelievedHitActor;
var vector BelievedHitLocation;
var float averdt;
var bool bFirstGo;

// COMBO-BLAST: client, the shot's DoClientTrace already showed our combo blast (sent with
// NewNet_ServerStartFire). Server, the same flag as received, for this shot's DoTrace.
var bool bPredictedCombo;

// QUEUED-SHOT: client, StartFire queued this shot behind the other mode's refire, so
// PlayFiring sends it when it fires (see NewNet_ShockRifle.NewNet_ClientStartFire)
var bool bQueuedShot;

function PlayFiring()
{
   super.PlayFiring();

   if(Level.NetMode != NM_Client || !BS_xPlayer(Level.GetLocalPlayerController()).UseNewNet())
       return;
   if(bSkipNextEffect)
   {
      bSkipNextEffect=false;
      Weapon.ClientStopFire(0);
   }
   else if(bQueuedShot)
   {
      // QUEUED-SHOT: fires now, so send it now, then stop as an unqueued shot does
      bQueuedShot=false;
      NewNet_ShockRifle(Weapon).NewNet_SendStartFire(ThisModeNum);
      bSkipNextEffect=false; // DoInstantFireEffect set it for a PlayFiring that already happened
      Weapon.ClientStopFire(0);
   }
   else
       CheckFireEffect();
}

function CheckFireEffect()
{
   if(Level.NetMode == NM_Client && Instigator.IsLocallyControlled())
   {
       DoFireEffect();
   }
}

function DoTrace(Vector Start, Rotator Dir)
{
    local Vector X, End, HitLocation, HitNormal, RefNormal;
    local Actor Other;
    local int Damage;
    local bool bDoReflect;
    local int ReflectNum;
    local vector PawnHitLocation;
    local actor AltOther;
	local vector AltHitlocation,altHitNormal,altPawnHitLocation;
	local float f;
    local bool bPredicted;
    local UTComp_ShockProjectile Ball;
    local BS_xPlayer MismatchPC;

//	local vector ShockLoc;

    if(!bUseEnhancedNetCode)
    {
        super.DoTrace(Start,Dir);
        return;
    }

    // EXACT-STAMP: the shot fires a tick or more after the RPC measured PingDT; adding the
    // server time since makes the rewind land on S + DT, what the client saw
    if(bStampPending)
    {
        PingDT += NewNet_ShockRifle(Weapon).M.ClientTimeStamp - StampTakenAt;
        bStampPending = false;
    }

    // COMBO-BLAST: one shot's worth
    bPredicted = bPredictedCombo;
    bPredictedCombo = false;

    // Hit Mismatch Sound: the first segment is compared with the client's own trace
    if(bFirstGo)
    {
        MismatchPC = BS_xPlayer(Instigator.Controller);
        if(MismatchPC != None)
            MismatchPC.bHitCounted = false;
    }

	MaxRange();

    ReflectNum = 0;

    while (true)
    {
        TimeTravel(pingDT);
        bDoReflect = false;
        X = class'BS_xPlayer'.static.AimVector(Dir); // nearest, not down: see BS_xPlayer.AlignToView
        End = Start + TraceRange * X;

        if(PingDT <=0.0)
            Other = Weapon.Trace(HitLocation,HitNormal,End,Start,true);
        else
            Other = DoTimeTravelTrace(HitLocation, HitNormal, End, Start);

        if(Other!=None && Other.IsA('PawnCollisionCopy'))
        {
             PawnHitLocation = HitLocation + PawnCollisionCopy(Other).CopiedPawn.Location - Other.Location;
             Other=PawnCollisionCopy(Other).CopiedPawn;
        }
        else
        {
            PawnHitLocation = HitLocation;
        }

        if(bFirstGo && bBelievesHit && !(Other == BelievedHitActor))
        {

            if(ReflectNum==0)
            {
                f = 0.01;
                while(abs(f) < (0.04 + 2.0*AverDT))
                {

                    TimeTravel(PingDT-f);
                    if((PingDT-f) <=0.0)
                          AltOther = Weapon.Trace(AltHitLocation,AltHitNormal,End,Start,true);
                    else
                          AltOther = DoTimeTravelTrace(AltHitLocation, AltHitNormal, End, Start);

                    if(AltOther!=None && AltOther.IsA('PawnCollisionCopy'))
                    {
                         AltPawnHitLocation = AltHitLocation + PawnCollisionCopy(AltOther).CopiedPawn.Location - AltOther.Location;
                         AltOther=PawnCollisionCopy(AltOther).CopiedPawn;
                    }
                    else
                         AltPawnHitLocation=AltHitLocation;

                    if(altOther == BelievedHitACtor)
                    {
                    //   Log("Fixed At"@f@"with max"@(0.04 + 2.0*AverDT));
                       Other=altOther;
                       PawnHitLocation=AltPawnHitLocation;
                       HitLocation=AltHitLocation;
                       f=10.0;
                    }
                    if(f > 0.00)
                        f = -1.0*f;
                    else
                        f = -1.0*f+0.01;
                }
              //  if(abs(f)<9.0)
                //   log("Failed to fix");
            }
        }
        else if(bFirstGo && !bBelievesHit && Other!=None && (Other.IsA('xpawn') || Other.IsA('Vehicle')))
        {
            if(ReflectNum==0)
            {
                f = 0.01;
                while(abs(f) < (0.04 + 2.0*AverDT))
                {
                    AltOther=None;
                    TimeTravel(PingDT-f);
                    if((PingDT-f) <=0.0)
                          AltOther = Weapon.Trace(AltHitLocation,AltHitNormal,End,Start,true);
                    else
                          AltOther = DoTimeTravelTrace(AltHitLocation, AltHitNormal, End, Start);

                    if(AltOther!=None && AltOther.IsA('PawnCollisionCopy'))
                    {
                         AltPawnHitLocation = AltHitLocation + PawnCollisionCopy(AltOther).CopiedPawn.Location - AltOther.Location;
                         AltOther=PawnCollisionCopy(AltOther).CopiedPawn;
                    }
                    else
                         AltPawnHitLocation=AltHitLocation;

                    if(altOther == None || !(altOther.IsA('xpawn') || altOther.IsA('Vehicle')))
                    {
                     //  Log("Reverse Fixed At"@f);
                       Other=altOther;
                       PawnHitLocation=AltPawnHitLocation;
                       HitLocation=altHitLocation;
                       f=10.0;
                    }
                    if(f > 0.00)
                        f = -1.0*f;
                    else
                        f = -1.0*f+0.01;
                }
                //if(abs(f)<9.0)
                //   log("Failed to reverse fix");
            }
        }
        bFirstGo=false;
        UnTimeTravel();

        if ( Other != None && (Other != Instigator || ReflectNum > 0) )
        {
            if (bReflective && Other.IsA('xPawn') && xPawn(Other).CheckReflect(PawnHitLocation, RefNormal, DamageMin*0.25))
            {
                bDoReflect = true;
                HitNormal = Vect(0,0,0);
            }
            else if ( !Other.bWorldGeometry )
            {
				Damage = DamageMin;
				if ( (DamageMin != DamageMax) && (FRand() > 0.5) )
					Damage += Rand(1 + DamageMax - DamageMin);
                Damage = Damage * DamageAtten;

				// Update hit effect except for pawns (blood) other than vehicles.
               	if ( Other.IsA('Vehicle') || (!Other.IsA('Pawn') && !Other.IsA('HitScanBlockingVolume')) )
					WeaponAttachment(Weapon.ThirdPersonActor).UpdateHit(Other, PawnHitLocation, HitNormal);

                // COMBO-BLAST: our client already showed the blast for its own ball, so
                // SuperExplosion skips sending it the sound and marks the blast it spawns
                if(bPredicted && Other.Instigator == Instigator)
                {
                    Ball = UTComp_ShockProjectile(Other);
                    if(Ball != None)
                    {
                        bPredicted = false;
                        Ball.bComboPredicted = true;
                    }
                }

               	Other.TakeDamage(Damage, Instigator, PawnHitLocation, Momentum*X, DamageType);
                if(Ball != None)
                    Ball.bComboPredicted = false; // in case it survived
                HitNormal = Vect(0,0,0);
            }
            else if ( WeaponAttachment(Weapon.ThirdPersonActor) != None )
				WeaponAttachment(Weapon.ThirdPersonActor).UpdateHit(Other,PawnHitLocation,HitNormal);
        }
        else
        {
            HitLocation = End;
            HitNormal = Vect(0,0,0);
			WeaponAttachment(Weapon.ThirdPersonActor).UpdateHit(Other,PawnHitLocation,HitNormal);
        }

        // Hit Mismatch Sound: a shield reflect is left out, the client's trace doesn't test it
        if(MismatchPC != None)
        {
            if(!bDoReflect)
                MismatchPC.CheckHitMismatch(bBelievesHit, BelievedHitActor, Other);
            MismatchPC = None;
        }

        SpawnBeamEffect(Start, Dir, HitLocation, HitNormal, ReflectNum);

        if (bDoReflect && ++ReflectNum < 4)
        {
            //Log("reflecting off"@Other@Start@HitLocation);
            Start = HitLocation;
            Dir = Rotator(RefNormal); //Rotator( X - 2.0*RefNormal*(X dot RefNormal) );
        }
        else
        {
            break;
        }
    }

}

function DoInstantFireEffect()
{
   if(Level.NetMode == NM_Client && Instigator.IsLocallyControlled())
   {
       bSkipNextEffect=true; // set first: DoClientTrace reads it (COMBO-BLAST)
       DoFireEffect();
   }
}

function DoFireEffect()
{
    local Vector StartTrace;
    local Rotator R, Aim;

    if(!bUseEnhancedNetCode && Level.NetMode != NM_Client)
    {
        super.DoFireEffect();
        return;
    }

    Instigator.MakeNoise(1.0);

    if(bUseReplicatedRot)
    {
        if(bUseReplicatedInfo)
            StartTrace=savedVec;
        else
            StartTrace = Instigator.Location + Instigator.EyePosition();
        R=SavedRot;
        if(Instigator.PointOfView())
        {
            Aim = AdjustAim(StartTrace, AimError);
            R = rotator(vector(Aim) + VRand()*FRand()*Spread);
        }
        bUseReplicatedInfo=false;
        bUseReplicatedRot=false;
	}
    else
    {
        // the to-hit trace always starts right in front of the eye
        StartTrace = Instigator.Location + Instigator.EyePosition();
        Aim = AdjustAim(StartTrace, AimError);
	    R = rotator(vector(Aim) + VRand()*FRand()*Spread);
    }
    if(Level.NetMode == NM_Client)
        DoClientTrace(StartTrace, R);
    else
        DoTrace(StartTrace, R);
}

// Lag-compensated trace, see MutUTComp.TimeTravelTrace
function Actor DoTimeTravelTrace(Out vector Hitlocation, out vector HitNormal, vector End, vector Start)
{
    return NewNet_ShockRifle(Weapon).M.TimeTravelTrace(Weapon, Instigator, HitLocation, HitNormal, End, Start);
}

function TimeTravel(float delta)
{
    if(NewNet_ShockRifle(Weapon).M == none)
        foreach Weapon.DynamicActors(class'MutUTComp',NewNet_ShockRifle(Weapon).M)
            break;

    NewNet_ShockRifle(Weapon).M.TimeTravelCopies(Delta, Instigator);
}

function UnTimeTravel()
{
    NewNet_ShockRifle(Weapon).M.UnTimeTravelCopies();
}



simulated function DoClientTrace(Vector Start, Rotator Dir)
{
    local Vector X, End, HitLocation, HitNormal, RefNormal;
    local Actor Other;
    local bool bDoReflect;
    local int ReflectNum;

	MaxRange();

    ReflectNum = 0;
    while (true)
    {
        bDoReflect = false;
        X = class'BS_xPlayer'.static.AimVector(Dir); // nearest, not down: see BS_xPlayer.AlignToView
        End = Start + TraceRange * X;

        Other = Weapon.Trace(HitLocation, HitNormal, End, Start, true);

        if ( Other != None && (Other != Instigator || ReflectNum > 0) )
        {
            if (bReflective && Other.IsA('xPawn') && xPawn(Other).CheckReflect(HitLocation, RefNormal, DamageMin*0.25))
            {
                bDoReflect = true;
                HitNormal = Vect(0,0,0);
            }
            else if ( !Other.bWorldGeometry )
            {
                // COMBO-HIDE: our own ball, hidden until the server's combo removes it
                // COMBO-BLAST: true when it also showed the blast, which it may only do
                // for a shot being sent now (DoInstantFireEffect), so the flag goes with it
                if(Other.Instigator == Instigator && NewNet_ShockProjectile(Other) != None
                    && NewNet_ShockProjectile(Other).ClientComboHide(bSkipNextEffect))
                    bPredictedCombo = true;

				// Update hit effect except for pawns (blood) other than vehicles.
               	if (WeaponAttachment(Weapon.ThirdPersonActor) != None && (Other.IsA('Vehicle') || (!Other.IsA('Pawn') && !Other.IsA('HitScanBlockingVolume'))))
					WeaponAttachment(Weapon.ThirdPersonActor).UpdateHit(Other, HitLocation, HitNormal);

                HitNormal = Vect(0,0,0);
            }
            else if ( WeaponAttachment(Weapon.ThirdPersonActor) != None )
				WeaponAttachment(Weapon.ThirdPersonActor).UpdateHit(Other,HitLocation,HitNormal);
        }
        else
        {
            HitLocation = End;
            HitNormal = Vect(0,0,0);
            if(WeaponAttachment(Weapon.ThirdPersonActor) != None)
                WeaponAttachment(Weapon.ThirdPersonActor).UpdateHit(Other,HitLocation,HitNormal);
        }

        SpawnClientBeamEffect(Start, Dir, HitLocation, HitNormal, ReflectNum);

        if (bDoReflect && ++ReflectNum < 4)
        {
            //Log("reflecting off"@Other@Start@HitLocation);
            Start = HitLocation;
            Dir = Rotator(RefNormal); //Rotator( X - 2.0*RefNormal*(X dot RefNormal) );
        }
        else
        {
            break;
        }
    }
}

simulated function SpawnClientBeamEffect(Vector Start, Rotator Dir, Vector HitLocation, Vector HitNormal, int ReflectNum)
{
    NewNet_ShockRifle(Weapon).SpawnBeamEffect(Hitlocation, hitnormal, start, dir, reflectnum);
}

function SpawnBeamEffect(Vector Start, Rotator Dir, Vector HitLocation, Vector HitNormal, int ReflectNum)
{
    local ShockBeamEffect Beam;
    local int TeamNum;

    TeamNum=255;
    if(Instigator != None && Instigator.Controller != None)
        TeamNum = class'TeamColorManager'.static.GetTeamNum(Instigator.Controller,Level);

    if(!bUseEnhancedNetCode)
    {
        if (Weapon != None)
        {
            Beam = Weapon.Spawn(Class'TeamColorShockBeamEffect',,, Start, Dir);
            if(Beam != None && TeamColorShockBeamEffect(Beam) != None)
                TeamColorShockBeamEffect(Beam).TeamNum = TeamNum;

            if (ReflectNum != 0) Beam.Instigator = None; // prevents client side repositioning of beam start
                Beam.AimAt(HitLocation, HitNormal);
        }
        return;
    }

    if (Weapon != None)
    {
        Beam = Weapon.Spawn(BeamEffectClass,Weapon.Owner,, Start, Dir);
       if(Beam != None && TeamColorShockBeamEffect(Beam) != None)
            TeamColorShockBeamEffect(Beam).TeamNum = TeamNum;        
        if (ReflectNum != 0) Beam.Instigator = None; // prevents client side repositioning of beam start
            Beam.AimAt(HitLocation, HitNormal);
    }
}


DefaultProperties
{
    BeamEffectClass=Class'NewNet_ShockBeamEffect'
}

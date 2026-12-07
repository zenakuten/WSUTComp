
//-----------------------------------------------------------
//
//-----------------------------------------------------------
class NewNet_LinkFire extends UTComp_LinkFire;

var float PingDT;
var bool bUseEnhancedNetCode;

// Last lag-compensated beam trace, reused between hits when
// MutUTComp.bLimitLinkBeamTraces is on
var float NextLagCompTraceTime;
var Actor LastTraceOther;
var float LastTraceHitDist;
var Pawn LastTraceLockedPawn;

// LINK-AIM: the client sends each hit of this beam with its own aim (ClientBeamHit),
// see MutUTComp.bClientLinkBeamHits. Server only.
var bool bClientBeamHits;
var int ServerHits;      // hits the server's own fire timer made since the press
var int AcceptedHits;    // hits done since the press: the client's, and the server's fallback ones
var float BeamTokens;    // hit allowance, refilled at the fire rate, see TakeBeamToken
var float BeamTokenTime;

// LINK-BEAM-LOCAL: client, the server's hidden copy of the local player's beam, whose
// link state the local beam (Beam) shows, see UpdateLocalBeam
var NewNet_LinkBeamEffect ServerBeam;

simulated function ModeTick(float dt)
{
	local Vector StartTrace, EndTrace, V, X, Y, Z;
	local Vector HitLocation, HitNormal, EndEffect;
	local Actor Other;
	local Rotator Aim;
	local UTComp_LinkGun LinkGun;
	local float Step, ls;
	local bot B;
	local bool bShouldStop, bIsHealingObjective;
	local LinkBeamEffect LB;
	local bool bNeedRevert;
	local vector PawnHitLocation;
    local int i;

    if(!bUseEnhancedNetCode || Instigator.Role < Role_Authority)
    {
        if(bIsFiring && Instigator.Role < ROLE_Authority) // LINK-BEAM-LOCAL
            UpdateLocalBeam();
        super.ModeTick(dt);
        return;
    }

    if ( !bIsFiring )
    {
		bInitAimError = true;
        // The next beam starts with a fresh lag-compensated trace
        NextLagCompTraceTime = 0;
        LastTraceOther = None;
        return;
    }

    LinkGun = UTComp_LinkGun(Weapon);

    if ( LinkGun.Links < 0 )
    {
        //log("warning:"@Instigator@"linkgun had"@LinkGun.Links@"links");
        LinkGun.Links = 0;
    }

    ls = LinkScale[Min(LinkGun.Links,5)];
    
    // Clean out the lockingpawns list
	for (i=0; i<LinkGun.LockingPawns.Length; i++)
		if (LinkGun.LockingPawns[i] == none)
			LinkGun.LockingPawns.Remove(i, 1);

    if ( myHasAmmo(LinkGun) && ((UpTime > 0.0) || (Instigator.Role < ROLE_Authority)) )
    {
        UpTime -= dt;

		// the to-hit trace always starts right in front of the eye
		LinkGun.GetViewAxes(X, Y, Z);
		StartTrace = GetFireStart( X, Y, Z);
        TraceRange = default.TraceRange + LinkGun.Links*250;

        if ( Instigator.Role < ROLE_Authority )
        {
			if ( Beam == None )
				ForEach Weapon.DynamicActors(class'LinkBeamEffect', LB )
					if ( !LB.bDeleteMe && (LB.Instigator != None) && (LB.Instigator == Instigator) )
					{
						Beam = LB;
						break;
					}

			if ( Beam != None )
				LockedPawn = Beam.LinkedPawn;
		}

        if ( LockedPawn != None )
			TraceRange *= 1.5;

        if ( Instigator.Role == ROLE_Authority )
		{
		    if ( bDoHit )
			    LinkGun.ConsumeAmmo(ThisModeNum, AmmoPerFire);

			B = Bot(Instigator.Controller);
			if ( (B != None) && (PlayerController(B.Squad.SquadLeader) != None) && (B.Squad.SquadLeader.Pawn != None) )
			{
				if ( IsLinkable(B.Squad.SquadLeader.Pawn)
					&& (B.Squad.SquadLeader.Pawn.Weapon != None && B.Squad.SquadLeader.Pawn.Weapon.GetFireMode(1).bIsFiring)
					&& (VSize(B.Squad.SquadLeader.Pawn.Location - StartTrace) < TraceRange) )
				{
					Other = Weapon.Trace(HitLocation, HitNormal, B.Squad.SquadLeader.Pawn.Location, StartTrace, true);
					if ( Other == B.Squad.SquadLeader.Pawn )
					{
						B.Focus = B.Squad.SquadLeader.Pawn;
						if ( B.Focus != LockedPawn )
							SetLinkTo(B.Squad.SquadLeader.Pawn);
						B.SetRotation(Rotator(B.Focus.Location - StartTrace));
 						X = Normal(B.Focus.Location - StartTrace);
 					}
 					else if ( B.Focus == B.Squad.SquadLeader.Pawn )
						bShouldStop = true;
				}
 				else if ( B.Focus == B.Squad.SquadLeader.Pawn )
					bShouldStop = true;
			}
		}

		if ( LockedPawn != None )
		{
			EndTrace = LockedPawn.Location + LockedPawn.BaseEyeHeight*Vect(0,0,0.5); // beam ends at approx gun height
			if ( Instigator.Role == ROLE_Authority )
			{
				V = Normal(EndTrace - StartTrace);
				if ( (V dot X < LinkFlexibility) || LockedPawn.Health <= 0 || LockedPawn.bDeleteMe || (VSize(EndTrace - StartTrace) > 1.5 * TraceRange) )
				{
					SetLinkTo( None );
				}
			}
		}

        if ( LockedPawn == None )
        {
            if ( Bot(Instigator.Controller) != None )
            {
				if ( bInitAimError )
				{
					CurrentAimError = AdjustAim(StartTrace, AimError);
					bInitAimError = false;
				}
				else
				{
					BoundError();
					CurrentAimError.Yaw = CurrentAimError.Yaw + Instigator.Rotation.Yaw;
				}

				// smooth aim error changes
				Step = 7500.0 * dt;
				if ( DesiredAimError.Yaw ClockWiseFrom CurrentAimError.Yaw )
				{
					CurrentAimError.Yaw += Step;
					if ( !(DesiredAimError.Yaw ClockWiseFrom CurrentAimError.Yaw) )
					{
						CurrentAimError.Yaw = DesiredAimError.Yaw;
						DesiredAimError = AdjustAim(StartTrace, AimError);
					}
				}
				else
				{
					CurrentAimError.Yaw -= Step;
					if ( DesiredAimError.Yaw ClockWiseFrom CurrentAimError.Yaw )
					{
						CurrentAimError.Yaw = DesiredAimError.Yaw;
						DesiredAimError = AdjustAim(StartTrace, AimError);
					}
				}
				CurrentAimError.Yaw = CurrentAimError.Yaw - Instigator.Rotation.Yaw;
				if ( BoundError() )
					DesiredAimError = AdjustAim(StartTrace, AimError);
				CurrentAimError.Yaw = CurrentAimError.Yaw + Instigator.Rotation.Yaw;

				if ( Instigator.Controller.Target == None )
					Aim = Rotator(Instigator.Controller.FocalPoint - StartTrace);
				else
					Aim = Rotator(Instigator.Controller.Target.Location - StartTrace);

				Aim.Yaw = CurrentAimError.Yaw;

				// save difference
				CurrentAimError.Yaw = CurrentAimError.Yaw - Instigator.Rotation.Yaw;
			}
			// AIM-NOBOTS: the full aim pass (BS_xPlayer.AdjustAim) traces and picks a
			// target only to warn bots and monsters of incoming fire (InstantWarnTarget);
			// for a player it then returns CrosshairAim. With none in the game, skip to it.
			else if ( Level.Game.NumBots == 0 && BS_xPlayer(Instigator.Controller) != None
				&& !Level.Game.IsA('Invasion') )
				Aim = BS_xPlayer(Instigator.Controller).CrosshairAim(StartTrace, false);
			else
	            Aim = GetPlayerAim(StartTrace, AimError);

            X = Vector(Aim);
            EndTrace = StartTrace + TraceRange * X;
        }

    //    Other = Weapon.Trace(HitLocation, HitNormal, EndTrace, StartTrace, true);

        if(PingDT > 0.0 && CanReuseLagCompTrace())
        {
            // Between hits, reuse the last lag-compensated trace instead of moving
            // every collision copy again. The beam still follows the player's aim;
            // only its length comes from the last trace.
            Other = LastTraceOther;
            HitLocation = StartTrace + Normal(EndTrace - StartTrace) * LastTraceHitDist;
            PawnHitLocation = HitLocation;
        }
        else
        {
            if(PingDT <=0.0)
                Other = Weapon.Trace(HitLocation,HitNormal,EndTrace,StartTrace,true);
            else
            {
                TimeTravel(PingDT);
                bNeedRevert=true;
                Other = DoTimeTravelTrace(HitLocation, HitNormal, EndTrace, StartTrace);
            }

            if(Other!=None && Other.IsA('PawnCollisionCopy'))
            {
                 PawnHitLocation = HitLocation + PawnCollisionCopy(Other).CopiedPawn.Location - Other.Location;
                 Other=PawnCollisionCopy(Other).CopiedPawn;
            }
            else
            {
                PawnHitLocation = HitLocation;
            }

            if(bNeedRevert)
                SaveLagCompTrace(Other, VSize(HitLocation - StartTrace));
        }

        if ( Other != None && Other != Instigator )
			EndEffect = HitLocation;
		else
			EndEffect = EndTrace;

		if ( Beam != None )
			Beam.EndEffect = EndEffect;

		if ( Instigator.Role < ROLE_Authority )
		{
			if ( LinkGun.ThirdPersonActor != None )
			{
				if ( LinkGun.Linking || ((Other != None) && (Instigator.PlayerReplicationInfo.Team != None) && Other.TeamLink(Instigator.PlayerReplicationInfo.Team.TeamIndex)) )
				{
					if (Instigator.PlayerReplicationInfo.Team == None || Instigator.PlayerReplicationInfo.Team.TeamIndex == 0)
						LinkAttachment(LinkGun.ThirdPersonActor).SetLinkColor( LC_Red );
					else
						LinkAttachment(LinkGun.ThirdPersonActor).SetLinkColor( LC_Blue );
				}
				else
				{
					if ( LinkGun.Links > 0 )
						LinkAttachment(LinkGun.ThirdPersonActor).SetLinkColor( LC_Gold );
					else
						LinkAttachment(LinkGun.ThirdPersonActor).SetLinkColor( LC_Green );
				}
			}
    	    if(bNeedRevert)
                 UnTimeTravel();
			return;
		}
        if ( Other != None && Other != Instigator )
        {
            // target can be linked to
            if ( IsLinkable(Other) )
            {
                if ( Other != lockedpawn )
                    SetLinkTo( Pawn(Other) );

                if ( lockedpawn != None )
                    LinkBreakTime = LinkBreakDelay;
            }
            else
            {
                // stop linking
                if ( lockedpawn != None )
                {
                    if ( LinkBreakTime <= 0.0 )
                        SetLinkTo( None );
                    else
                        LinkBreakTime -= dt;
                }

                // beam is updated every frame, but damage is only done based on the firing rate
                if ( bDoHit )
                    bIsHealingObjective = DoBeamDamage(LinkGun, Other, HitLocation, PawnHitLocation, X); // LINK-AIM: moved
			}
		}

		// vehicle healing
		if ( bDoHit && Vehicle(LockedPawn) != None )
			HealLinkedVehicle(LinkGun, Vehicle(LockedPawn)); // LINK-AIM: moved
		LinkGun(Weapon).Linking = (LockedPawn != None) || bIsHealingObjective;

		if ( bShouldStop )
			B.StopFiring();
		else
		{
			// beam effect is created and destroyed when firing starts and stops
			if ( (Beam == None) && bIsFiring )
			{
				Beam = Weapon.Spawn( BeamEffectClass, Instigator );

				// vary link volume to make sure it gets replicated (in case owning player changed it client side)
				if ( SentLinkVolume == Default.LinkVolume )
					SentLinkVolume = Default.LinkVolume + 1;
				else
					SentLinkVolume = Default.LinkVolume;
			}

			if ( Beam != None )
			{
				if ( LinkGun.Linking || ((Other != None) && (Instigator.PlayerReplicationInfo.Team != None) && Other.TeamLink(Instigator.PlayerReplicationInfo.Team.TeamIndex)) )
				{
					Beam.LinkColor = Instigator.PlayerReplicationInfo.Team.TeamIndex + 1;
					if ( LinkGun.ThirdPersonActor != None )
					{
						if ( Instigator.PlayerReplicationInfo.Team == None || Instigator.PlayerReplicationInfo.Team.TeamIndex == 0 )
							LinkAttachment(LinkGun.ThirdPersonActor).SetLinkColor( LC_Red );
						else
							LinkAttachment(LinkGun.ThirdPersonActor).SetLinkColor( LC_Blue );
					}
				}
				else
				{
					Beam.LinkColor = 0;
					if ( LinkGun.ThirdPersonActor != None )
					{
						if ( LinkGun.Links > 0 )
							LinkAttachment(LinkGun.ThirdPersonActor).SetLinkColor( LC_Gold );
						else
							LinkAttachment(LinkGun.ThirdPersonActor).SetLinkColor( LC_Green );
					}
				}

				Beam.Links = LinkGun.Links;
				Instigator.AmbientSound = BeamSounds[Min(Beam.Links,3)];
				Instigator.SoundVolume = SentLinkVolume;
				Beam.LinkedPawn = LockedPawn;
				Beam.bHitSomething = (Other != None);
				Beam.EndEffect = EndEffect;
			}
		}
    }
    else
        StopFiring();

    bStartFire = false;
    bDoHit = false;
    if(bNeedRevert)
        UnTimeTravel();
}



// LINK-AIM: what a beam hit does to a target that can't be linked to: damage, or
// healing a friendly objective. Moved unchanged from ModeTick, which still calls it
// for the server's own hits; ClientBeamHit calls it for a client's. Returns whether
// a friendly objective is being healed.
function bool DoBeamDamage(UTComp_LinkGun LinkGun, Actor Other, vector HitLocation, vector PawnHitLocation, vector X)
{
    local DestroyableObjective HealObjective;
    local ONSPowerNode Node;
    local int AdjustedDamage, i;
    local float DamageAmount;
    local bool bHealing;

    if ( Beam != None )
        Beam.bLockedOn = false;

    Instigator.MakeNoise(1.0);

    AdjustedDamage = AdjustLinkDamage( LinkGun, Other, Damage );

    if ( !Other.bWorldGeometry )
    {
        if ( Level.Game.bTeamGame && Pawn(Other) != None && Pawn(Other).PlayerReplicationInfo != None
            && Pawn(Other).PlayerReplicationInfo.Team == Instigator.PlayerReplicationInfo.Team) // so even if friendly fire is on you can't hurt teammates
            AdjustedDamage = 0;

        HealObjective = DestroyableObjective(Other);
        if ( HealObjective == None )
            HealObjective = DestroyableObjective(Other.Owner);
        if ( HealObjective != None && HealObjective.TeamLink(Instigator.GetTeamNum()) )
        {
            SetLinkTo(None);
            bHealing = true;

            // snarf healbonus
            //NodeHealBonus
            Node = ONSPowerNode(HealObjective);
            DamageAmount = (AdjustedDamage*NodeHealBonusPct/100)/(LinkGun.LockingPawns.Length+1)*2;

            //if node has shield, check config value and disable bonus if needed
            if(!bNodeHealBonusForLockedNodes && Node.Shield != none && !Node.Shield.bHidden)
                DamageAmount = 0;

            if (!HealObjective.HealDamage(AdjustedDamage / (LinkGun.LockingPawns.Length + 1), Instigator.Controller, DamageType))
            {
                LinkGun.ConsumeAmmo(ThisModeNum, -AmmoPerFire);
            }
            else
            {
                if (ShouldGetHealBonus(Instigator.Controller, Node) && ONSPlayerReplicationInfo(Instigator.Controller.PlayerReplicationInfo) != None && Node != None)
                {
                    ONSPlayerReplicationInfo(Instigator.Controller.PlayerReplicationInfo).AddHealBonus(DamageAmount / Node.DamageCapacity * Node.Score);
                }
                for (i=0; i<LinkGun.LockingPawns.Length; i++)
                {
                    HealObjective.HealDamage(AdjustedDamage / (LinkGun.LockingPawns.Length+1), LinkGun.LockingPawns[i].Controller, DamageType);
                    //snarf healbonus
                    if (ShouldGetHealBonus(LinkGun.LockingPawns[i].Controller, Node))
                    {
                        if (ONSPlayerReplicationInfo(LinkGun.LockingPawns[i].Controller.PlayerReplicationInfo) != None)
                        {
                            ONSPlayerReplicationInfo(LinkGun.LockingPawns[i].Controller.PlayerReplicationInfo).AddHealBonus(DamageAmount / Node.DamageCapacity * Node.Score);
                        }
                    }
                }
            }
        }
        else if(HealObjective != None)
        {
            // snarf from ONSPlus
            DamageAmount = AdjustedDamage;

            if (DamageType != None)
                DamageAmount *= DamageType.default.VehicleDamageScaling;

            if (Instigator != None)
            {
                if (Instigator.HasUDamage())
                    DamageAmount *= 2;

                DamageAmount *= Instigator.DamageScaling;
            }

            DamageAmount = FMin(HealObjective.Health, DamageAmount) / HealObjective.DamageCapacity;

            for (i=0; i<LinkGun.LockingPawns.Length; i++)
                HealObjective.AddScorer(LinkGun.LockingPawns[i].Controller, DamageAmount / (LinkGun.LockingPawns.Length + 1));

            // Remove players added score but give him credit for destruction of node :)
            if (Weapon != none)
                HealObjective.AddScorer(Pawn(Weapon.Owner).Controller, -(DamageAmount - (DamageAmount / (LinkGun.LockingPawns.Length + 1))));

            Other.TakeDamage(AdjustedDamage, Instigator, HitLocation, MomentumTransfer * X, DamageType);
        }
        else
        {
            Other.TakeDamage(AdjustedDamage, Instigator, PawnHitLocation, MomentumTransfer*X, DamageType);
        }

        if ( Beam != None )
            Beam.bLockedOn = true;
    }

    return bHealing;
}

// LINK-AIM: healing the vehicle the beam is linked to, on a hit. Moved unchanged from ModeTick.
function HealLinkedVehicle(UTComp_LinkGun LinkGun, Vehicle LinkedVehicle)
{
    local int AdjustedDamage, i;
    local float DamageAmount, score;

    AdjustedDamage = Damage * (1.5*Linkgun.Links+1) * Instigator.DamageScaling;
    if (Instigator.HasUDamage())
        AdjustedDamage *= 2;
    if (!LinkedVehicle.HealDamage(AdjustedDamage, Instigator.Controller, DamageType))
        LinkGun.ConsumeAmmo(ThisModeNum, -AmmoPerFire);
    else
    {
        score = 1;
        if(LinkedVehicle.default.Health >= VehicleHealScore)
            score = LinkedVehicle.default.Health / VehicleHealScore;
        DamageAmount = (AdjustedDamage*NodeHealBonusPct/100)/(LinkGun.LockingPawns.Length+1);

        if (ONSPlayerReplicationInfo(Instigator.Controller.PlayerReplicationInfo) != None && !LinkedVehicle.IsVehicleEmpty())
            ONSPlayerReplicationInfo(Instigator.Controller.PlayerReplicationInfo).AddHealBonus(DamageAmount / LinkedVehicle.default.Health * score);

        for (i=0; i<LinkGun.LockingPawns.Length; i++)
        {
            if(LinkedVehicle.HealDamage(AdjustedDamage / (LinkGun.LockingPawns.Length + 1), LinkGun.LockingPawns[i].Controller, DamageType))
            {
                if (ONSPlayerReplicationInfo(LinkGun.LockingPawns[i].Controller.PlayerReplicationInfo) != None && !LinkedVehicle.IsVehicleEmpty())
                    ONSPlayerReplicationInfo(LinkGun.LockingPawns[i].Controller.PlayerReplicationInfo).AddHealBonus(DamageAmount / LinkedVehicle.default.Health * score);
            }
        }
    }
}

// LINK-AIM: server, one hit a client sent (NewNet_LinkGun.NewNet_ServerBeamHit). Does what
// a bDoHit tick does, but traced along the aim and from the eye position the client had,
// rewound by this hit's own lag. Linking and the beam's look stay with ModeTick.
// bCheckHit/ClientHitActor: Hit Mismatch Sound, what the client's own trace hit (None for a
// miss), compared with this hit. Not while linked: the beam then ends at the linked pawn.
function ClientBeamHit(float ClientPingDT, rotator R, vector V, optional bool bCheckHit, optional Actor ClientHitActor)
{
    local UTComp_LinkGun LinkGun;
    local vector X, Y, Z, StartTrace, EndTrace, HitLocation, HitNormal, PawnHitLocation;
    local Actor Other;
    local bool bIsHealingObjective;
    local BS_xPlayer MismatchPC;

    LinkGun = UTComp_LinkGun(Weapon);
    if(!myHasAmmo(LinkGun))
        return;

    if(bCheckHit && LockedPawn == None)
    {
        MismatchPC = BS_xPlayer(Instigator.Controller);
        if(MismatchPC != None)
            MismatchPC.bHitCounted = false;
    }

    AcceptedHits++;
    PingDT = ClientPingDT; // the beam's other traces use the newest lag too
    LinkGun.ConsumeAmmo(ThisModeNum, AmmoPerFire);

    if(Instigator.PointOfView())
    {
        // behind view: the server's own crosshair aim, as the shock beam does
        LinkGun.GetViewAxes(X, Y, Z);
        StartTrace = GetFireStart(X, Y, Z);
        X = Vector(GetPlayerAim(StartTrace, AimError));
    }
    else
    {
        X = Vector(R);
        if(NewNet_LinkGun(Weapon).M.IsReasonableFireStart(Instigator, V, ClientPingDT))
            StartTrace = V + X*Instigator.CollisionRadius; // as LinkFire.GetFireStart
        else
            StartTrace = GetFireStart(X, Y, Z);
    }

    TraceRange = default.TraceRange + LinkGun.Links*250;
    if ( LockedPawn != None )
    {
        TraceRange *= 1.5;
        EndTrace = LockedPawn.Location + LockedPawn.BaseEyeHeight*Vect(0,0,0.5); // beam ends at approx gun height
    }
    else
        EndTrace = StartTrace + TraceRange * X;

    if(ClientPingDT <= 0.0)
        Other = Weapon.Trace(HitLocation,HitNormal,EndTrace,StartTrace,true);
    else
    {
        TimeTravel(ClientPingDT);
        Other = DoTimeTravelTrace(HitLocation, HitNormal, EndTrace, StartTrace);
    }

    if(PawnCollisionCopy(Other) != None)
    {
        PawnHitLocation = HitLocation + PawnCollisionCopy(Other).CopiedPawn.Location - Other.Location;
        Other = PawnCollisionCopy(Other).CopiedPawn;
    }
    else
        PawnHitLocation = HitLocation;

    // With bLimitLinkBeamTraces, the ticks after this hit reuse its rewound trace
    // instead of making their own, so client hits cost no extra traces
    if(ClientPingDT > 0.0 && NewNet_LinkGun(Weapon).M.bLimitLinkBeamTraces)
        SaveLagCompTrace(Other, VSize(HitLocation - StartTrace));

    if ( Other != None && Other != Instigator && !IsLinkable(Other) )
        bIsHealingObjective = DoBeamDamage(LinkGun, Other, HitLocation, PawnHitLocation, X);
    if(MismatchPC != None)
        MismatchPC.CheckHitMismatch(ClientHitActor != None, ClientHitActor, Other);
    if ( Vehicle(LockedPawn) != None )
        HealLinkedVehicle(LinkGun, Vehicle(LockedPawn));
    LinkGun.Linking = (LockedPawn != None) || bIsHealingObjective;

    if(ClientPingDT > 0.0)
        UnTimeTravel();
}

// LINK-AIM: server. Hits are allowed at the fire rate, with up to 2 saved, so a hit held
// back by the network can catch up but pressing fire repeatedly can't hit faster.
// Worked out only when a hit asks, from the time since the last ask.
function bool TakeBeamToken()
{
    BeamTokens = FMin(BeamTokens + (Level.TimeSeconds - BeamTokenTime) / FireRate, 2.0);
    BeamTokenTime = Level.TimeSeconds;
    if(BeamTokens < 1.0)
        return false;
    BeamTokens -= 1.0;
    return true;
}

// LINK-AIM: while the client sends the hits, the server's fire timer only keeps the beam
// alive. It hits by itself (as before) only when the client's hits fall 2 behind it.
function DoFireEffect()
{
    if(!bClientBeamHits)
    {
        Super.DoFireEffect();
        return;
    }

    UpTime = FireRate+0.1;
    if(++ServerHits - AcceptedHits >= 2 && TakeBeamToken())
    {
        bDoHit = true;
        AcceptedHits++;
    }
}

// LINK-BEAM-LOCAL: client, every frame the local player's beam is firing, before the
// stock client ModeTick (which aims the beam and sets its end point). Spawns the local
// beam on the first frame and gives it the link state of the server's hidden copy once
// that arrives. The release (StopFiring) destroys the local beam right away.
simulated function UpdateLocalBeam()
{
    local NewNet_LinkBeamEffect LB;

    // Role: the stock client code may have picked up a replicated (hidden) beam as Beam
    if(Beam == None || Beam.bDeleteMe || Beam.Role < ROLE_Authority)
    {
        if(!myHasAmmo(LinkGun(Weapon)))
            return;

        // Copies from an earlier press are still on their way out; this beam's comes later
        foreach Weapon.DynamicActors(class'NewNet_LinkBeamEffect', LB)
            if(LB.bOwnerCopy)
                LB.bStale = true;
        ServerBeam = None;

        Beam = Weapon.Spawn(BeamEffectClass, Instigator);
        if(Beam == None)
            return;
    }

    if(ServerBeam == None || ServerBeam.bDeleteMe)
    {
        ServerBeam = None;
        foreach Weapon.DynamicActors(class'NewNet_LinkBeamEffect', LB)
            if(LB.bOwnerCopy && !LB.bStale && !LB.bDeleteMe)
            {
                ServerBeam = LB;
                break;
            }
    }

    if(ServerBeam != None)
    {
        Beam.Links = ServerBeam.Links;
        Beam.LinkColor = ServerBeam.LinkColor;
        Beam.LinkedPawn = ServerBeam.LinkedPawn;
        Beam.bLockedOn = ServerBeam.bLockedOn;
        Beam.bHitSomething = ServerBeam.bHitSomething;
    }
    else
    {
        // Until the server's state arrives: no link, the gun's own link count
        Beam.Links = LinkGun(Weapon).Links;
        Beam.LinkColor = 0;
        Beam.LinkedPawn = None;
    }
}

// LINK-AIM: client, every hit of a beam that sends its own hits
function PlayFiring()
{
    if(Weapon.Role < ROLE_Authority && NewNet_LinkGun(Weapon).bSendBeamHits)
        NewNet_LinkGun(Weapon).NewNet_SendBeamHit();
    Super.PlayFiring();
}

// Lag-compensated trace, see MutUTComp.TimeTravelTrace
function Actor DoTimeTravelTrace(Out vector Hitlocation, out vector HitNormal, vector End, vector Start)
{
    return NewNet_LinkGun(Weapon).M.TimeTravelTrace(Weapon, Instigator, HitLocation, HitNormal, End, Start);
}

// Damage and healing only land on bDoHit ticks, so between hits the beam can
// reuse its last lag-compensated trace for a short time. A change of linked
// pawn forces a fresh trace, since the trace aims at the linked pawn.
function bool CanReuseLagCompTrace()
{
    local MutUTComp M;

    M = NewNet_LinkGun(Weapon).M;
    return !bDoHit && M != None && M.bLimitLinkBeamTraces
        && Level.TimeSeconds < NextLagCompTraceTime
        && LockedPawn == LastTraceLockedPawn
        && (LastTraceOther == None || !LastTraceOther.bDeleteMe);
}

function SaveLagCompTrace(Actor TraceOther, float HitDist)
{
    local MutUTComp M;

    LastTraceOther = TraceOther;
    LastTraceHitDist = HitDist;
    LastTraceLockedPawn = LockedPawn;

    M = NewNet_LinkGun(Weapon).M;
    if(M != None)
        NextLagCompTraceTime = Level.TimeSeconds + M.LinkBeamTraceInterval;
}

function TimeTravel(float delta)
{
    if(NewNet_LinkGun(Weapon).M == none)
        foreach Weapon.DynamicActors(class'MutUTComp',NewNet_LinkGun(Weapon).M)
            break;

    NewNet_LinkGun(Weapon).M.TimeTravelCopies(Delta, Instigator);
}

function UnTimeTravel()
{
    NewNet_LinkGun(Weapon).M.UnTimeTravelCopies();
}


DefaultProperties
{
    BeamEffectClass=Class'NewNet_LinkBeamEffect' // LINK-BEAM-LOCAL
}


class UTComp_xPawn extends ModernPawn;

#exec TEXTURE IMPORT FILE=Textures\purpmark.dds Name=PurpleMarker
#exec OBJ LOAD FILE=Textures\WSDeRez.utx PACKAGE=WSUTComp

var array<Material> SavedSkins;
var bool bSkinsSaved;
var color SavedColor, ShieldColor, linkcolor, shockcolor, lgcolor;
var bool bShieldActive, bLinkActive, bShockActive, bLGActive, overlayactive, beffectscleared;
var PlayerController LocalPC;
var PlayerController Pc;
var bool bWeaponsLocked;


var UTComp_ServerReplicationInfo RepInfo;
var color BrightSkinColors[8];

var byte OldPawnTeam;
var byte OldLocalPCTeam;

var EDoubleClickDir OldDodgeDir;
var int MultiDodgesRemaining;

// Steep slope clearance (see ApplySlopeClearance)
var vector SlopeNormal;
var UTComp_SlopeClearance SlopeHelper;

// UpdateEyeHeight related
var EPhysics OldPhysics2;
var vector OldLocation;
var float OldBaseEyeHeight;
var int IgnoreZChangeTicks;
var float EyeHeightOffset;

var UTComp_Settings Settings;

var bool InSpawnProtection;
var bool OldInSpawnProtection;

// Server: last seen values of the replicated properties the engine changes natively
// without marking the pawn net-dirty (see Tick)
var Material RepOverlayMaterial;
var float RepOverlayTimer;
var name RepAnimAction;
var bool bRepSimulateGravity;
var float lastSkinUpdateTime;

// Brightskin materials of this pawn, reused by every ColorSkins call: one Combiner per skin
// slot and one ConstantColor (UTComp skin colour, slot 0). They come from Level.ObjectPool
// and go back in Destroyed. ColorSkins runs at least twice per life (Setup, end of spawn
// protection) and used to build new objects each time; those piled up until the next
// garbage collection, which on a client is usually the map change.
var array<Combiner> SkinCombiners;
var ConstantColor SkinColor;

var byte SpawnVehicleTeam; // see EncroachingOn; 255 = off

// The local player's UTComp_SkinCache (see SkinVariant), and its skin variants.
var UTComp_SkinCache SkinCache;
const SKIN_DM = 0;
const SKIN_RED = 1;
const SKIN_BLUE = 2;

var Material DeResMatColored0, DeResMatColored1;
var ColorModifier DeResModifier0;
var ColorModifier DeResModifier1;

// Is this pawn being viewed in 3p right now? Set by BS_xPlayer.ClientSetBehindView on the
// owning client and mirrored onto the server pawn by ServerSetBehindView. Not config and not
// carried across pawns: a freshly spawned pawn is in 1p, which is what PointOfView() below
// reports to the engine when the controller possesses it.
var bool bBehindViewActive;

// Client-side cache of the last validly-posed 3p weapon muzzle ('tip' bone) location.
// Beam effects fall back to this when the attachment tip isn't posed yet - notably the first
// shot of a fire held through a weapon switch, where the fresh attachment hasn't rendered so
// GetTipLocation() would return garbage. The previous weapon's muzzle is a close stand-in.
var vector LastMuzzleTip;
var bool bHasMuzzleTip;
var Actor LastSeenAttachment;
var float AttachmentChangeTime;

// copy/pasta from vehicle
var float TPCamDistance;
var vector   TPCamWorldOffset; // Applied in world space after vehicle transform.
var float DesiredTPCamDistance, LastCameraCalcTime, CameraSpeed; //for smoothly interpolating TPCamDistance to new value
var Range    TPCamDistRange;

// PUSH-GRACE: the pushes (velocity changes from hits) this pawn got lately, recorded by
// AddVelocity and read by MutUTComp.IsReasonableFireStart. Pushes less than
// PUSH_BURST_GAP apart count as one burst: when it started, when the latest push came
// and the sum of their sizes (uu/s). Server only in practice: only it applies damage.
var float NewNetPushStart, NewNetPushLast, NewNetPushSpeed; // PUSH-GRACE
const PUSH_BURST_GAP = 0.5;                                  // PUSH-GRACE

replication
{
  reliable if (Role==ROLE_Authority)
     MultiDodgesRemaining, InSpawnProtection;

  unreliable if (Role==Role_authority)
     bShieldActive, bLinkActive, bShockActive, bLGactive, overlayActive;

  unreliable if (Role==ROLE_Authority && !bNetOwner)
     ClientPlayModelHitSound;
}

simulated event PostBeginPlay() 
{
    super.PostBeginPlay();

    // AllObjects walks the whole object table, so use the instance BS_xPlayer caches.
    // It is unset between BS_xPlayer's PostBeginPlay and PostNetBeginPlay on a client,
    // and BS_xPlayer.Destroyed clears it on the server whenever any player leaves:
    // fall back to the scan once, then re-cache so later pawns skip it.
    Settings = class'UTComp_Settings'.default.instance;
    if (Settings == None)
    {
        foreach AllObjects(class'UTComp_Settings', Settings)
            break;
        if (Settings != None)
            class'UTComp_Settings'.default.instance = Settings;
    }
}

simulated event PostNetBeginPlay()
{
    super.PostNetBeginPlay();
    OldBaseEyeHeight = default.BaseEyeHeight;
    OldLocation = Location;
}

function int ShieldAbsorb( int dam )
{
   if(RepInfo==None || RepInfo.bShieldFix)
       return NewShieldAbsorb(dam);
   return Super.ShieldAbsorb(dam);
}

function int NewShieldAbsorb(int dam)
{
	local float Big,Small, Absorbed, remaining, Damage;

    damage = dam;

    if ( ShieldStrength == 0 )
    {
        return damage;
    }
	SetOverlayMaterial( ShieldHitMat, ShieldHitMatTime, false );
	PlaySound(sound'WeaponSounds.ArmorHit', SLOT_Pain,2*TransientSoundVolume,,400);

    Small=SmallShieldStrength;
    Big = ShieldStrength-Small;

    //Absorb 100% of shield above 100
    if ( ShieldStrength > 100 )
    {
		Absorbed = ShieldStrength - 100;
		if ( Absorbed >= damage )
		{
			ShieldStrength -= damage;
			return 0;
		}
		else
		{
            ShieldStrength = 100;
			damage -= Absorbed;
		}
	}
    //Absorb 75% of remaining damage to Big Shield
	if(Big > 0)
	{
	    if(Big >= round(0.75*Damage))
	    {
            absorbed = round(0.75*damage);
            ShieldStrength-= absorbed;
            Damage-=absorbed;
            if(ShieldStrength < SmallShieldStrength)
	            SmallShieldStrength = ShieldStrength;
	        return Damage;
	    }
	    else
	    {
	        Absorbed = ShieldStrength - SmallShieldStrength;
	        Remaining = round(Absorbed*0.3333333);
            ShieldStrength = SmallShieldStrength;
            damage-=Absorbed;
            damage-=Remaining;
        }
	}
	//Absorb 50% of remaining damage to Small Shield
	if(SmallShieldStrength >= round(0.5*damage))
	{
         absorbed = round(0.5*damage);
         ShieldStrength-=absorbed;
         Damage-=Absorbed;
         SmallShieldStrength = ShieldStrength;

         return Damage + Remaining;
    }
    else
    {
        Damage-=ShieldStrength;
        ShieldStrength=0;
        SmallShieldStrength=0;

        return Damage + Remaining;
    }
}


event Landed(vector HitNormal)
{
    super.Landed(HitNormal);

    // RepInfo replicates as a separate actor and can still be None on a client early in a
    // map; resolve it lazily like the other call sites, and guard the deref. A late RepInfo
    // must not poison MultiDodgesRemaining (leaving it stuck at 0), which would make the
    // client never treat dodge landings as dodges and desync landing position vs the server.
    if (RepInfo == None)
        foreach DynamicActors(Class'UTComp_ServerReplicationInfo', RepInfo)
            break;

    if (RepInfo != None)
        MultiDodgesRemaining = RepInfo.MaxMultiDodges;
}

simulated function UpdatePrecacheMaterials()
{
	Level.AddPrecacheMaterial(Material'PurpleMarker');
	Super.UpdatePrecacheMaterials();
}

/* --- changed from xPawn's GetTeamNum() to get rid of a bug when
    getting team number in a vehicle client-side ---*/

simulated function int GetTeamNum()
{
    if ( Controller != None )
		return Controller.GetTeamNum();
	if ( (DrivenVehicle != None) && (DrivenVehicle.Controller != None) )
		return DrivenVehicle.Controller.GetTeamNum();
	if ( OldController != None )
		return OldController.GetTeamNum();
    if( PlayerReplicationInfo == none)
	{
        if(DrivenVehicle!=None)
            return DrivenVehicle.GetTeamNum();
        return 255;
	}
	if(PlayerReplicationInfo.Team==None)
        return 255;
    return PlayerReplicationInfo.Team.TeamIndex;
}

simulated function TickFX(float DeltaTime)
{
	local int i,NumSkins;
	local int colormode;

    if ( SimHitFxTicker != HitFxTicker )
    {
        ProcessHitFX();
    }

	if(bInvis && !bOldInvis) // Going invisible
	{
		if ( Left(string(Skins[0]),21) ~= "UT2004PlayerSkins.Xan" )
			Skins[2] = Material(DynamicLoadObject("UT2004PlayerSkins.XanMk3V2_abdomen", class'Material'));

		// Save the 'real' non-invis skin
		NumSkins = Clamp(Skins.Length,2,4);

		for ( i=0; i<NumSkins; i++ )
		{
			RealSkins[i] = Skins[i];
			Skins[i] = InvisMaterial;
		}

		// Remove/disallow projectors on invisible people
		Projectors.Remove(0, Projectors.Length);
		bAcceptsProjectors = false;

		// Invisible - no shadow
		if(PlayerShadow != None)
			PlayerShadow.bShadowActive = false;

		// No giveaway flames either
		RemoveFlamingEffects();
	}
	else if(!bInvis && bOldInvis) // Going visible
	{
		NumSkins = Clamp(Skins.Length,2,4);

		for ( i=0; i<NumSkins; i++ )
			Skins[i] = RealSkins[i];

		bAcceptsProjectors = Default.bAcceptsProjectors;

		if(PlayerShadow != None)
			PlayerShadow.bShadowActive = true;
	}

	bOldInvis = bInvis;

    bDrawCorona = ( !bNoCoronas && !bInvis && (Level.NetMode != NM_DedicatedServer)	&& !bPlayedDeath && (Level.GRI != None) && Level.GRI.bAllowPlayerLights
					&& (PlayerReplicationInfo != None) && Min(RepInfo.EnableBrightSkinsMode, FindSkinMode()) < 3);


	if ( bDrawCorona && (PlayerReplicationInfo.Team != None) )
	{
	    ColorMode=GetColorMode();
        if(ColorMode==0)
		    Texture = Texture'xEffects.GoldGlow';
		else if (ColorMode==1)
		    texture = texture'RedMarker_t';
		else if(ColorMode==2)
            texture = texture'BlueMarker_t';
        else if(ColorMode==3)
            texture = texture'PurpleMarker';
        else if ( PlayerReplicationInfo.Team.TeamIndex == 0 )
			texture = Texture'RedMarker_t';
		else
			Texture = Texture'BlueMarker_t';
	}
}

simulated function string GetDefaultCharacter()
{
    local int i;
    if(Level.NetMode==NM_DedicatedServer || Settings == None)
        return placedcharactername;

    if(!PawnIsEnemyOrBlue(True))
    {
        for(i=0; i<Settings.ClanSkins.Length; i++)
            if(PlayerReplicationInfo!=None && InStrNonCaseSensitive(PlayerReplicationInfo.PlayerName, Settings.ClanSkins[i].PlayerName))
                return IsAcceptable(Settings.ClanSkins[i].ModelName);
    }

    if(PawnIsEnemyOrBlue(Settings.bEnemyBasedModels))
        return IsAcceptable(Settings.BlueEnemyModelName);
    else
        return IsAcceptable(Settings.RedTeammateModelName);
}

/* -- S2 in S -- */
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

simulated function bool ShouldForceModel()
{
   if(Level.NetMode==NM_DedicatedServer || Settings == None)
       return true;

   if(PawnIsEnemyOrBlue(Settings.bEnemyBasedModels))
       return Settings.bBlueEnemyModelsForced;
   else
       return Settings.bRedTeammateModelsForced;
}

/*  Includes all defualt characters as of ECE release  */
simulated static function string IsAcceptable(string S)
{
    if (S~="Abaddon");
    else if (S~="Ambrosia");
    else if (S~="Annika");
    else if (S~="Arclite");
    else if (S~="Aryss");
    else if (S~="Asp");
    else if (S~="Axon");
    else if (S~="Azure");
    else if (S~="Baird");
    else if (S~="Barktooth");
    else if (S~="BlackJack");
    else if (S~="Brock");
    else if (S~="Brutalis");
    else if (S~="Cannonball");
    else if (S~="Cathode");
    else if (S~="ClanLord");
    else if (S~="Cleopatra");
    else if (S~="Cobalt");
    else if (S~="Corrosion");
    else if (S~="Cyclops");
    else if (S~="Damarus");
    else if (S~="Diva");
    else if (S~="Divisor");
    else if (S~="Domina");
    else if (S~="Dominator");
    else if (S~="Drekorig");
    else if (S~="Enigma");
    else if (S~="Faraleth");
    else if (S~="Fate");
    else if (S~="Frostbite");
    else if (S~="Gaargod");
    else if (S~="Garrett");
    else if (S~="Gkublok");
    else if (S~="Gorge");
    else if (S~="Greith");
    else if (S~="Guardian");
    else if (S~="Harlequin");
    else if (S~="Horus");
    else if (S~="Hyena");
    else if (S~="Jakob");
    else if (S~="Kaela");
    else if (S~="Kane");
    else if (S~="Karag");
    else if (S~="Komek");
    else if (S~="Kraagesh");
    else if (S~="Kragoth");
    else if (S~="Lauren");
    else if (S~="Lilith");
    else if (S~="Makreth");
    else if (S~="Malcolm");
    else if (S~="Mandible");
    else if (S~="Matrix");
    else if (S~="Mekkor");
    else if (S~="Memphis");
    else if (S~="Mokara");
    else if (S~="Motig");
    else if (S~="Mr.Crow");
    else if (S~="Nebri");
    else if (S~="Ophelia");
    else if (S~="Othello");
    else if (S~="Outlaw");
    else if (S~="Prism");
    else if (S~="Rae");
    else if (S~="Rapier");
    else if (S~="Ravage");
    else if (S~="Reinha");
    else if (S~="Remus");
    else if (S~="Renegade");
    else if (S~="Riker");
    else if (S~="Roc");
    else if (S~="Romulus");
    else if (S~="Rylisa");
    else if (S~="Sapphire");
    else if (S~="Satin");
    else if (S~="Scarab");
    else if (S~="Selig");
    else if (S~="Siren");
    else if (S~="Skakruk");
    else if (S~="Skrilax");
    else if (S~="Subversa");
    else if (S~="Syzygy");
    else if (S~="Tamika");
    else if (S~="Thannis");
    else if (S~="Torch");
    else if (S~="Thorax");
    else if (S~="Virus");
    else if (S~="Widowmaker");
    else if (S~="Wraith");
    else if (S~="Xan");
    else if (S~="Zarina");
    else return "Jakob";

    return S;
}

simulated function Tick(float DeltaTime)
{
    local UTComp_PRI uPRI;
    local bool bProtected;

    if(RepInfo==None)
        foreach DynamicActors(Class'UTComp_ServerReplicationInfo', RepInfo)
            break;

    // ModernPawn's and xPawn's Ticks do nothing on a dedicated server
    if(Level.NetMode != NM_DedicatedServer)
        super.Tick(DeltaTime);

    if(Role == ROLE_Authority && Level != None && Level.Game != None)
    {
        // Any script write to a replicated variable marks the pawn net-dirty for
        // every connection, even when the value is unchanged, so only write on a
        // change. The engine changes the four Rep* properties natively without
        // marking the pawn dirty. Writing every tick used to get those changes sent
        // straight away, so a change to one of them still triggers the write.
        bProtected = Level.TimeSeconds - SpawnTime < DeathMatch(Level.Game).SpawnProtectionTime;
        if(bProtected != InSpawnProtection
            || OverlayMaterial != RepOverlayMaterial || OverlayTimer != RepOverlayTimer
            || AnimAction != RepAnimAction || bSimulateGravity != bRepSimulateGravity)
        {
            InSpawnProtection = bProtected;
            RepOverlayMaterial = OverlayMaterial;
            RepOverlayTimer = OverlayTimer;
            RepAnimAction = AnimAction;
            bRepSimulateGravity = bSimulateGravity;
        }
    }

    if(Level.NetMode==NM_DedicatedServer)
    {
        return;
    }

    if(LocalPC==None)
        LocalPC=Level.GetLocalPlayerController();

    // Cache the 3p weapon muzzle ('tip' bone) so beam effects start at the right place. The
    // catch: after a weapon switch the fresh attachment settles/brings-up over ~1s, during
    // which its tip bone rides low (GetTipLocation() reports a too-low muzzle even though the
    // attachment has already rendered). A beam fired in that window - the "fire held through a
    // weapon switch" glitch - would start from the low, wrong spot. So we hold off updating the
    // cache until the attachment has been stable past that settle window; meanwhile the cache
    // keeps the PREVIOUS weapon's fully-raised muzzle, a good stand-in for that first beam. The
    // shock refire is ~0.7s, so the settle window sits between the 1st (~0.3s) and 2nd (~1.0s,
    // already settled) post-switch beam.
    if(WeaponAttachment != LastSeenAttachment)
    {
        LastSeenAttachment = WeaponAttachment;
        AttachmentChangeTime = Level.TimeSeconds;
    }
    if(WeaponAttachment != None
       && (Level.TimeSeconds - AttachmentChangeTime) >= 0.75
       && (Level.TimeSeconds - WeaponAttachment.LastRenderTime) < 0.5)
    {
        LastMuzzleTip = WeaponAttachment.GetTipLocation();
        bHasMuzzleTip = true;
    }

    if(ShouldUpdateSkin())
    {
        ColorSkins();
    }

    // bNoTeamBeacon is never cleared once set, so skip the lookup after that.
    if(!bNoTeamBeacon && LocalPC!=None && LocalPC.PlayerReplicationInfo!=None && LocalPC.PlayerReplicationInfo.bOnlySpectator)
    {
        uPRI=class'UTComp_Util'.static.GetUTCompPRI(LocalPC.PlayerReplicationInfo);
        if(uPRI!=None && uPRI.CoachTeam != 255)
            if(uPRI.CoachTeam!=GetTeamNum())
                 bNoTeamBeacon=True;
    }
    // Only on this pawn's own UTComp skin (its pooled SkinColor in a Combiner): a Combiner
    // with a ConstantColor could also be a package material that other pawns share.
    if((bEffectsCleared && !OverlayActive) || SkinColor == None || Skins.Length==0 || Combiner(Skins[0]) == None || Combiner(Skins[0]).Material2 != SkinColor)
        return;
    MakeOverlay();

}

simulated function bool IsSpawnProtectionEnabled()
{
	return InSpawnProtection;
}

simulated function bool ShouldUpdateSkin()
{
    local bool shouldUpdate;
    local bool GameEnded;
    local bool spawnProtectionChanged;
    local int ViewerTeam;

    // Throttle first: same result, and it skips the two IsInState calls on most frames.
    if((Level.TimeSeconds - lastSkinUpdateTime) < 0.166)
        return false;

    if(IsInState('Dying') || Controller != None && Controller.IsInState('Dead'))
        return false;

    lastSkinUpdateTime = Level.TimeSeconds;

   if(LocalPC==None)
       LocalPC=Level.GetLocalPlayerController();

    if(LocalPC != None && LocalPC.IsInState('GameEnded'))
        GameEnded=true;

    shouldUpdate = (GetTeamNum() != OldPawnTeam);
    // GetViewerTeam inlined (this runs ~6 times a second per pawn): a spectator's colours
    // follow the team of the player they watch.
    if(LocalPC != None)
    {
        if(LocalPC.PlayerReplicationInfo != None && LocalPC.PlayerReplicationInfo.bOnlySpectator && Pawn(LocalPC.ViewTarget) != None)
            ViewerTeam = Pawn(LocalPC.ViewTarget).GetTeamNum();
        else
            ViewerTeam = LocalPC.GetTeamNum();
        shouldUpdate = shouldUpdate || ViewerTeam != OldLocalPCTeam;
    }
    spawnProtectionChanged = IsSpawnProtectionEnabled() != OldInSpawnProtection;
    shouldUpdate = (shouldUpdate || spawnProtectionChanged) && !GameEnded;
    OldInSpawnProtection = IsSpawnProtectionEnabled();

    return shouldUpdate;
}

/* -- manages the hit effects for skins
   really big hack necessitated by dx9 renderer --
   Tick only calls this while Skins[0] shows SkinColor, so it is changed directly. */
simulated function MakeOverlay()
{
    if(!overlayActive)
    {
         if(SkinColor.Color!=SavedColor)
         {
             SkinColor.Color=SavedColor;
             OverlayMaterial=None;
         }
         // Nothing to show or undo: Tick stops calling this until the next flash.
         bEffectsCleared=True;
         return;
    }
    if(bShieldActive)
    {
        if(SkinColor.Color!=ShieldColor)
        {
            SkinColor.Color=ShieldColor;
            bEffectsCleared=False;
        }
        return;
    }
    if(bLinkActive && SkinColor.Color!=LinkColor)
    {
        SkinColor.Color=LinkColor;
        bEffectsCleared=False;
    }
    else if(bShockActive && SkinColor.Color!=ShockColor)
    {
        SkinColor.Color=ShockColor;
        bEffectsCleared=False;
    }
    else if(bLGActive)
    {
        SkinColor.Color=LGColor;
        bEffectsCleared=False;
    }
}

//ToDo -- move the overly timer to a separate timer class
simulated function SetOverlayMaterial( Material mat, float time, bool bOverride )
{
    if(RepInfo==None)
        foreach DynamicActors(Class'UTComp_ServerReplicationInfo', RepInfo)
            break;
    if(RepInfo!=None && RepInfo.EnableBrightSkinsMode == 3)
	{
        if(mat==Shader'XGameShaders.PlayerShaders.LinkHit')
        {
            if(!overlayactive || (OverlayActive && bLinkActive))
            {
                bLinkActive=True;
                overlayactive=true;
                SetTimer(0.150, false);
            }
        }
        else if(mat==Shader'UT2004Weapons.Shaders.ShockHitShader')
        {
           if(!overlayactive || (OverlayActive && bShockActive))
           {
               bShockActive=True;
               overlayactive=true;
               SetTimer(0.30, false);
           }
        }
        else if(mat==Shader'XGameShaders.PlayerShaders.LightningHit')
        {
            if(!overlayactive || (OverlayActive && bLGActive))
            {
                bLGActive=True;
                overlayactive=true;
                SetTimer(0.30, false);
            }
        }
        else if(mat==ShieldHitMat)
        {
            if(!overlayactive || (OverlayActive && bShieldActive))
            {
                bShieldActive=True;
                overlayactive=true;
                if(time==default.shieldhitmattime)
                    SetTimer(0.250, false);
                else
                    SetTimer(time*0.60, false);
            }
        }
        // Stock clears the overlay outright when it must stop showing, notably
        // xPawn.DeactivateSpawnProtection when a spawn-protected player fires: end the skin
        // flash with it, or MakeOverlay keeps painting the spawn-in ShieldColor over the new
        // skin colour until the timer. Inlined because Timer isn't simulated; the pending
        // timer is left alone (SetTimer here would cancel the Dying state's corpse Timer).
        else if(mat==None && bOverride && overlayActive)
        {
            bShieldActive=False;
            bLinkActive=False;
            bShockActive=False;
            bLGActive=False;
            overlayActive=False;
        }
    }
    if ( Level.bDropDetail || Level.DetailMode == DM_Low)
		time *= 0.75;
	Super.SetOverlayMaterial(mat,time,bOverride);
}

function timer()
{
    bShieldActive=False;
    bShockActive=False;
    bLGactive=False;
    bLinkActive=False;
    overlayactive=false;
}

simulated function Setup(xUtil.PlayerRecord rec, optional bool bLoadNow)
{
	if ( (rec.Species == None) || ForceDefaultCharacter() || (Level.NetMode!= NM_DedicatedServer && ShouldForceModel()))
		rec = class'xUtil'.static.FindPlayerRecord(GetDefaultCharacter());

    if(!ShouldUseModel(Rec.DefaultName) && Settings != None)
    {
        rec = class'xUtil'.static.FindPlayerRecord(Settings.FallbackCharacterName);
    }

    Species = rec.Species;
	RagdollOverride = rec.Ragdoll;
	if ( !Species.static.Setup(self,rec) )
	{
		rec = class'xUtil'.static.FindPlayerRecord(GetDefaultCharacter());
		if ( !Species.static.Setup(self,rec) )
			return;
	}
	ResetPhysicsBasedAnim();
	if(Level.NetMode==NM_DedicatedServer)
	    return;
    // Species.Setup has just put this record's skins on: colour those, not the ones saved
    // from an earlier Setup (xPawn.NotifyTeamChanged runs Setup again, maybe for a new model).
    bSkinsSaved=False;
    ColorSkins();
}

simulated function PlayModelHitSound(class<DamageType> DamageType)
{
    if (HeadVolume.bWaterVolume)
    {
        if (DamageType != None && DamageType.IsA('Drowned'))
            DemoPlaySound(GetSound(EST_Drown), SLOT_Pain, 1.5 * TransientSoundVolume);
        else
            DemoPlaySound(GetSound(EST_HitUnderwater), SLOT_Pain, 1.5 * TransientSoundVolume);
        return;
    }

    DemoPlaySound(SoundGroupClass.static.GetHitSound(), SLOT_Pain, 2 * TransientSoundVolume,, 200);
}

simulated function ClientPlayModelHitSound(class<DamageType> DamageType)
{
    PlayModelHitSound(DamageType);
}

simulated function PlayTakeHit(vector HitLocation, int Damage, class<DamageType> DamageType)
{
    PlayDirectionalHit(HitLocation);

    if (Level.TimeSeconds - LastPainSound < MinTimeBetweenPainSounds)
        return;

    LastPainSound = Level.TimeSeconds;

    if (Role == ROLE_Authority)
        ClientPlayModelHitSound(DamageType);
    else
        PlayModelHitSound(DamageType);
}

simulated function PlayDyingSound()
{
    if (bSkeletized)
        return;

    if (bGibbed)
    {
        DemoPlaySound(GibGroupClass.static.GibSound(), SLOT_Pain, 3.5 * TransientSoundVolume, true, 500);
        return;
    }

    if (HeadVolume.bWaterVolume)
    {
        DemoPlaySound(GetSound(EST_Drown), SLOT_Pain, 2.5 * TransientSoundVolume, true, 500);
        return;
    }

    DemoPlaySound(SoundGroupClass.static.GetDeathSound(), SLOT_Pain, 2.5 * TransientSoundVolume, true, 500);
}

simulated function ColorSkins()
{
    local int i;
    local Material M;

    if(Level.NetMode==NM_DedicatedServer)
        return;

    // While invisible, TickFX has swapped the first slots (up to 4) for InvisMaterial and
    // keeps the real ones in RealSkins until it swaps them back: recolour those, or the
    // brightskin shows on an invisible player (and stale skins come back after).
    for(i=0; i<Skins.Length; i++)
    {
        if(!bSkinsSaved)
        {
            if(bOldInvis && i < 4 && Skins[i] == InvisMaterial)
                M=RealSkins[i];
            else
                M=Skins[i];
            // SpeciesType.Setup only puts skins on the first time (and on a client team
            // change), and Setup runs again on every possess: a bot leaving a vehicle in ONS.
            // So a slot can still hold this pawn's own pooled Combiner. Saved as the original,
            // it became its own Material1 and the renderer recursed in
            // UCombiner::PreSetMaterial until the stack overflowed (the game froze). Keep the
            // original saved before it instead.
            if(M == None || i >= SkinCombiners.Length || M != SkinCombiners[i])
                SavedSkins[i]=M;
        }
        if(bOldInvis && i < 4)
        {
            RealSkins[i]=ChangeColorOfSkin(SavedSkins[i], i);
            Skins[i]=InvisMaterial;
        }
        else
            Skins[i]=ChangeColorOfSkin(SavedSkins[i], i);
    }
    bSkinsSaved=True;

    oldPawnTeam = GetTeamNum();
    if(LocalPC==None)
       LocalPC=Level.GetLocalPlayerController();
    if(LocalPC != None)
        OldLocalPCTeam = GetViewerTeam();
}

// The team the local player sees the game from: a spectator's is the team of the player
// they are watching (as in PawnIsEnemyOrBlue and IsTeammate), anyone else's is their own.
simulated function int GetViewerTeam()
{
    if(LocalPC == None)
    {
        LocalPC = Level.GetLocalPlayerController();
        if(LocalPC == None)
            return 255;
    }
    if(LocalPC.PlayerReplicationInfo != None && LocalPC.PlayerReplicationInfo.bOnlySpectator && Pawn(LocalPC.ViewTarget) != None)
        return Pawn(LocalPC.ViewTarget).GetTeamNum();
    return LocalPC.GetTeamNum();
}


simulated function material ChangeColorOfSkin(material SkinToChange, byte SkinNum)
{
    local byte SkinMode;
    if(RepInfo==None)
        foreach DynamicActors(Class'UTComp_ServerReplicationInfo', RepInfo)
            break;

    if(RepInfo!=None && RepInfo.EnableBrightSkinsMode==0)
        return SkinToChange;

    if(IsSpawnProtectionEnabled())
        return ChangeToUTCompSkin(SkinToChange, SkinNum);

    if(RepInfo!=None)
        SkinMode=Min(RepInfo.EnableBrightSkinsMode, FindSkinMode());
    else
        SkinMode=FindSkinMode();

    switch(SkinMode)
    {
        case 1: bUnlit=False;
                return ChangeOnlyColor(SkinToChange);
        case 2: bUnlit=True;
                return ChangeColorAndBrightness(SkinToChange, SkinNum);
        case 3: bUnlit=True;
                return ChangeToUTCompSkin(SkinToChange, SkinNum);
    }
    return SkinToChange;
}

simulated function byte FindSkinMode()
{
    if(Settings == None)
        return 0;

    if(PawnIsEnemyOrBlue(Settings.bEnemyBasedSkins))
        return  Settings.ClientSkinModeBlueEnemy;
    else
        return  Settings.ClientSkinModeRedTeammate;
}

simulated function int GetColorMode()
{
    local int mode;
    mode=Min(RepInfo.EnableBrightSkinsMode, FindSkinMode());
    switch(mode)
    {
        case 2:  return GetColorModeBright();
        case 1:  return GetColorModeEpic();
    }
    return 255;
}

simulated function int GetColorModeEpic()
{
    return GetDefaultEpicColorMode() - 1;
}

simulated function int GetColorModeBright()
{
    return GetDefaultBrightColorMode() % 4;
}

simulated function material ChangeOnlyColor(material SkinToChange)
{
    // If not on a team, force Deathmatch skin
    if(GetTeamNum() == 255)
        return SkinVariant(SkinToChange, SKIN_DM);

    switch(GetDefaultEpicColorMode())
    {
        case 1:  return SkinVariant(SkinToChange, SKIN_RED);
        case 2:  return SkinVariant(SkinToChange, SKIN_BLUE);
    }
    return SkinToChange;
}

simulated function material ChangeColorAndBrightness(material SkinToChange, int SkinNum)
{
    local Material M;

    // If not on a team, force Bright Deathmatch skin
    if(GetTeamNum() == 255)
    {
        M = SkinVariant(SkinToChange, SKIN_DM);
        if(SkinNum == 1) return M;
        return MakeBrightCombiner(M, GetSkinCombiner(SkinNum));
    }

    switch(GetDefaultBrightColorMode())
    {
        case 5:  M = SkinVariant(SkinToChange, SKIN_RED);  break;
        case 6:  M = SkinVariant(SkinToChange, SKIN_BLUE); break;
        default: return SkinToChange;
    }
    // The head (slot 1) and anything that isn't a texture stay as they are.
    if(SkinNum == 1 || Texture(M) == None)
        return M;
    return MakeBrightCombiner(M, GetSkinCombiner(SkinNum));
}

// MakeDMSkin, MakeRedSkin or MakeBlueSkin (Variant = SKIN_*) of Source. Each name lookup
// behind them runs once per level, through the local player's UTComp_SkinCache.
simulated function Material SkinVariant(Material Source, int Variant)
{
    local BS_xPlayer P;

    if(SkinCache == None)
    {
        if(LocalPC == None)
            LocalPC = Level.GetLocalPlayerController();
        P = BS_xPlayer(LocalPC);
        if(P == None)
            return MakeSkinVariant(Source, Variant);
        if(P.SkinCache == None)
            P.SkinCache = new class'UTComp_SkinCache';
        SkinCache = P.SkinCache;
    }
    return SkinCache.Get(Source, Variant);
}

// Uncached MakeDMSkin, MakeRedSkin or MakeBlueSkin (Variant = SKIN_*) of Source.
simulated static function Material MakeSkinVariant(Material Source, int Variant)
{
    switch(Variant)
    {
        case SKIN_RED:  return MakeRedSkin(Source);
        case SKIN_BLUE: return MakeBlueSkin(Source);
    }
    return MakeDMSkin(Source);
}

// This pawn's Combiner for skin slot SkinNum (see SkinCombiners). Every user sets
// CombineOperation, Material1 and Material2, so a reused one draws like a new one.
simulated function Combiner GetSkinCombiner(int SkinNum)
{
    if(SkinNum >= SkinCombiners.Length || SkinCombiners[SkinNum] == None)
        SkinCombiners[SkinNum] = Combiner(Level.ObjectPool.AllocateObject(class'Combiner'));
    return SkinCombiners[SkinNum];
}

simulated function material ChangeToUTCompSkin(material SkinToChange, byte SkinNum)
{
    local Combiner C;
    local int T;
    local bool bTeam;

    if(SkinNum>0) return SkinVariant(SkinToChange, SKIN_DM);

    // In Deathmatch, use default uncolored DM skins only if Enemy Based Skins is off.
    // If it's on, skip this and proceed to the combiner to colorize enemies.
    if(GetTeamNum() == 255 && (Settings == None || !Settings.bEnemyBasedSkins))
        return SkinVariant(SkinToChange, SKIN_DM);

    C=GetSkinCombiner(0);
    C.CombineOperation=CO_Add;
    C.Material1=SkinVariant(SkinToChange, SKIN_DM);

    if(Settings == None)
    {
        C.Material2=None;
        return C;
    }

    if(SkinColor == None)
        SkinColor=ConstantColor(Level.ObjectPool.AllocateObject(class'ConstantColor'));

    if(IsSpawnProtectionEnabled())
    {
        // Teammate (as the viewer sees it: a spectator through their view target) or, with
        // no teams, the local player's own pawn. Everyone has team 255 in DM, so comparing
        // teams alone gave every DM enemy the teammate colour.
        T = GetTeamNum();
        if(T != 255)
            bTeam = (T == GetViewerTeam());
        else
            bTeam = (Controller != None && PlayerController(Controller) == Level.GetLocalPlayerController());
        if(bTeam)
            SkinColor.Color=MakeClanSkin(Settings.SpawnProtectedUTCompSkinColorTeam);
        else
            SkinColor.Color=MakeClanSkin(Settings.SpawnProtectedUTCompSkinColor);
    }
    // Uses the relational check so Enemy-Based settings apply to the RGB colors
    else if(IsTeammate())
        SkinColor.Color=MakeClanSkin(Settings.RedTeammateUTCompSkinColor);
    else
        SkinColor.Color=MakeClanSkin(Settings.BlueEnemyUTCompSkinColor);

    SavedColor=SkinColor.Color;
    C.Material2=SkinColor;
    return C;
}

simulated function color MakeClanSkin(color PreviousColor)
{
    local int i;

    if(Settings == None)
        return PreviousColor;

    if(RepInfo==None || (RepInfo.bEnableClanSkins && !PawnIsEnemyOrBlue(True)))
    {
        for(i=0; i<Settings.ClanSkins.Length && PlayerReplicationInfo !=None; i++)
            if(InStrNonCaseSensitive(PlayerReplicationInfo.PlayerName, Settings.ClanSkins[i].PlayerName))
            {
                PreviousColor=Settings.ClanSkins[i].PlayerColor;
                break;
            }
    }
    return PreviousColor;
}

simulated static function Material MakeDMSkin(material SkinToChange)
{
    local string S;
    local material ReturnMaterial;

    S=String(SkinToChange);

    if(Right(S, 2)~="_0" || Right(S, 2)~="_1")
        ReturnMaterial=Material(DynamicLoadObject(Left(S, Len(S)-2), class'Material', true));
    else if(Right(S, 3)~="_0B" || Right(S, 3)~="_1B")
    {
        S=Left(S, Len(S)-3);
        if(Left(S, 6)~="Bright")
            ReturnMaterial=Material(DynamicLoadObject(Right(S, Len(S)-6), class'Material', true));
    }
    if(ReturnMaterial!=None)
        return ReturnMaterial;
    else
        return SkinToChange;
}

simulated static function Material MakeRedSkin(material SkinToChange)
{
    local string SkinString;
    local Material MaterialToReturn;

    SkinString=String(SkinToChange);

    if(Right(SkinString, 3)~="_0B" || Right(SkinString, 3)~="_1B")
        MaterialToReturn=material(DynamicLoadObject(Left(SkinString, Len(SkinString)-3)$"_0B", class'Material', true));
    else if(Right(SkinString, 2)~="_0" || Right(SkinString, 2)~="_1")
    {
        if(Left(SkinString, 10)~="PlayerSkin")
            MaterialToReturn=material(DynamicLoadObject("Bright"$Left(SkinString, Len(SkinString)-2)$"_0B", class'Material', true));
        if(MaterialToReturn==None)
            MaterialToReturn=material(DynamicLoadObject(Left(SkinString, Len(SkinString)-2)$"_0", class'Material', true));
    }
    else
    {
        MaterialToReturn=Material(DynamicLoadObject("Bright"$SkinString$"_0B", class'Material', true));
        if(MaterialToReturn==None)
            MaterialToReturn=Material(DynamicLoadObject(SkinString$"_0", class'Material', true));
    }
    if(MaterialToReturn!=None)
        return MaterialToReturn;
    else
        return SkinToChange;
}

simulated static function Material MakeBlueSkin(material SkinToChange)
{
    local string SkinString;
    local Material MaterialToReturn;

    SkinString=String(SkinToChange);

    if(Right(SkinString, 3)~="_0B" || Right(SkinString, 3)~="_1B")
        MaterialToReturn=material(DynamicLoadObject(Left(SkinString, Len(SkinString)-3)$"_1B", class'Material', true));
    else if(Right(SkinString, 2)~="_0" || Right(SkinString, 2)~="_1")
    {
        if(Left(SkinString, 10)~="PlayerSkin")
            MaterialToReturn=material(DynamicLoadObject("Bright"$Left(SkinString, Len(SkinString)-2)$"_1B", class'Material', true));
        if(MaterialToReturn==None)
            MaterialToReturn=material(DynamicLoadObject(Left(SkinString, Len(SkinString)-2)$"_1", class'Material', true));
    }
    else
    {
        MaterialToReturn=Material(DynamicLoadObject("Bright"$SkinString$"_1B", class'Material', true));
        if(MaterialToReturn==None)
            MaterialToReturn=Material(DynamicLoadObject(SkinString$"_1", class'Material', true));
    }
    if(MaterialToReturn!=None)
        return MaterialToReturn;
    else
        return SkinToChange;
}

simulated function material MakePurpleSkin(material SkinToChange)
{
   local combiner C;
   local combiner C2;

   C=New(None)class'Combiner';
   C2=New(None)class'Combiner';
   C.CombineOperation=CO_Subtract;
   C.Material1=MakeRedSkin(SkinToChange);
   C.Material2=MakeBlueSkin(SkinToChange);
   C2.CombineOperation=CO_Add;
   C2.Material1=C;
   C2.Material2=C.Material1;

   if(C.Material1.IsA('Texture'))
       return C2;
   else
       return ChangeOnlyColor(SkinToChange);
}

// Additive Combiner of M with itself, which brightens it. Fills C when given one (a pawn's
// reused SkinCombiners entry); the brightskins menu preview calls the MakeBright* helpers
// below, which make a new one.
simulated static function Combiner MakeBrightCombiner(material M, optional Combiner C)
{
    if(C == None)
        C=New(None)class'Combiner';
    C.CombineOperation=CO_Add;
    C.Material1=M;
    C.Material2=M;
    return C;
}

simulated static function material MakeBrightDMSkin(material SkinToChange)
{
    return MakeBrightCombiner(MakeDMSkin(SkinToChange));
}

simulated static function material MakeBrightRedSkin(material SkinToChange)
{
    local Material M;

    // Only a texture gets the brightening combiner; anything else is returned as is.
    M=MakeRedSkin(SkinToChange);
    if(Texture(M) == None)
        return M;
    return MakeBrightCombiner(M);
}

simulated static function material MakeBrightBlueSkin(material SkinToChange)
{
    local Material M;

    M=MakeBlueSkin(SkinToChange);
    if(Texture(M) == None)
        return M;
    return MakeBrightCombiner(M);
}

simulated function material MakeBrightPurpleSkin(material SkinToChange)
{
    local Combiner C;

    C=New(None)class'Combiner';
    C.CombineOperation=CO_Add;
    C.Material1=MakeRedSkin(SkinToChange);
    C.Material2=MakeBlueSkin(SkinToChange);
    if(C.Material1.IsA('Texture'))
        return C;
    else
        return ChangeOnlyColor(SkinToChange);
}



simulated function bool PawnIsEnemyOrBlue(bool bEnemyBased)
{
   local int LocalPlayerTeamNum;
   local int PawnTeamNum;
   local Pawn P;

   if(LocalPC==None)
       LocalPC=Level.GetLocalPlayerController();
   LocalPlayerTeamNum=LocalPC.GetTeamNum();
   PawnTeamNum=GetTeamNum();

   if(PawnTeamNum==255)
   {
       if(Controller==None || PlayerController(Controller)==None || PlayerController(Controller) !=LocalPC)
           return true;
       return false;
   }

   P = Pawn(LocalPC.ViewTarget);
   if(LocalPC.PlayerReplicationInfo.bOnlySpectator && P != None)
   {
       LocalPlayerTeamNum = P.GetTeamNum();
   }

   if(bEnemyBased && LocalPC.PlayerReplicationInfo!=None)
       return (PawnTeamNum!=LocalPlayerTeamNum);
   else
       return (PawnTeamNum==1);
}

simulated function color CapColor(color ColorToCap, optional int furthercap)
{
   ColorToCap.R=Min(ColorToCap.R, 128);
   ColorToCap.G=Min(ColorToCap.G, 128);
   ColorToCap.B=Min(ColorToCap.B, 128);
   if(furthercap != 0)
   {
      ColorToCap.R=Min(ColorToCap.R, furthercap);
      ColorToCap.G=Min(ColorToCap.G, furthercap);
      ColorToCap.B=Min(ColorToCap.B, furthercap);
   }
   return ColorToCap;
}

state Dying
{
    simulated function BeginState()
    {
	    Super.BeginState();
     	AmbientSound = None;
    	DarkSkinMe();
        if(Settings != none && Settings.bFastGhost)
        {
            LifeSpan=3.5;
            StartDeRes();
        }
    }
    simulated function DarkSkinMe()
    {
        if(Level.NetMode==NM_DedicatedServer || (Settings != None && !Settings.benableDarkSkinning))
            return;
        // Only this pawn's own pooled brightskin Combiner (mode 2 or 3); a Combiner from a
        // package (custom model skins) is shared by every pawn using it.
        if(SkinCombiners.Length > 0 && Skins.Length > 0 && Skins[0] == SkinCombiners[0])
            SkinCombiners[0].CombineOperation=CO_Use_Color_From_Material1;
        OverlayMaterial=None;
        bUnlit=False;
        ambientGlow=0;
    }
}

simulated function StartDeRes()
{
	local KarmaParamsSkel skelParams;
	local int i;

    if( Level.NetMode == NM_DedicatedServer )
        return;

	AmbientGlow=254;
	MaxLights=0;

	DeResFX = Spawn(class'DeResPart', self, , Location);
	if ( DeResFX != None )
	{
		DeResFX.Emitters[0].SkeletalMeshActor = self;
		DeResFX.SetBase(self);
        if(Settings != None && Settings.bColorGhost)
        {
            //DeResFX.Emitters[0].Opacity=0.50;
            SpriteEmitter(DeResFX.Emitters[0]).ColorScale[0].Color.R = Settings.DeResFXColor.R;
            SpriteEmitter(DeResFX.Emitters[0]).ColorScale[0].Color.G = Settings.DeResFXColor.G;
            SpriteEmitter(DeResFX.Emitters[0]).ColorScale[0].Color.B = Settings.DeResFXColor.B;
            SpriteEmitter(DeResFX.Emitters[0]).ColorScale[0].Color.A = Settings.DeResFXColor.A;
            SpriteEmitter(DeResFX.Emitters[0]).ColorScale[1].Color.R = Settings.DeResFXColor.R;
            SpriteEmitter(DeResFX.Emitters[0]).ColorScale[1].Color.G = Settings.DeResFXColor.G;
            SpriteEmitter(DeResFX.Emitters[0]).ColorScale[1].Color.B = Settings.DeResFXColor.B;
            SpriteEmitter(DeResFX.Emitters[0]).ColorScale[1].Color.A = Settings.DeResFXColor.A;
            SpriteEmitter(DeResFX.Emitters[0]).ColorScale[2].Color.R = Settings.DeResFXColor.R;
            SpriteEmitter(DeResFX.Emitters[0]).ColorScale[2].Color.G = Settings.DeResFXColor.G;
            SpriteEmitter(DeResFX.Emitters[0]).ColorScale[2].Color.B = Settings.DeResFXColor.B;
            SpriteEmitter(DeResFX.Emitters[0]).ColorScale[2].Color.A = Settings.DeResFXColor.A;        
        }
	}

    if(Settings != None && Settings.bColorGhost)
    {
        DeResModifier0 = ColorModifier(Level.ObjectPool.AllocateObject(class'ColorModifier'));
        DeResModifier0.Material = DeResMatColored0;
        DeResModifier0.AlphaBlend = true;
        DeResModifier0.RenderTwoSided = true;
        DeResModifier0.Color.R = Settings.DeResColor.R;
        DeResModifier0.Color.G = Settings.DeResColor.G;
        DeResModifier0.Color.B = Settings.DeResColor.B;
        DeResModifier0.Color.A = Settings.DeResColor.A;
        Skins[0] = DeResModifier0;

        DeResModifier1 = ColorModifier(Level.ObjectPool.AllocateObject(class'ColorModifier'));
        DeResModifier1.Material = DeResMatColored1;
        DeResModifier1.AlphaBlend = true;
        DeResModifier1.RenderTwoSided = true;
        DeResModifier1.Color.R = Settings.DeResColor.R;
        DeResModifier1.Color.G = Settings.DeResColor.G;
        DeResModifier1.Color.B = Settings.DeResColor.B;
        DeResModifier1.Color.A = Settings.DeResColor.A;
        Skins[1] = DeResModifier1;
    }
    else
    {
        Skins[0] = DeResMat0;
        Skins[1] = DeResMat1;
    }

	if ( Skins.Length > 2 )
	{
		for ( i=2; i<Skins.Length; i++ )
        {
            if(Settings.bColorGhost)
                Skins[i] = DeResModifier0;
            else
                Skins[i] = DeResMat0;
        }
	}

    if( Physics == PHYS_KarmaRagdoll )
    {
		// Attach bone lifter to raise body
        KAddBoneLifter('bip01 Spine', DeResLiftVel, DeResLateralFriction, DeResLiftSoftness);
        KAddBoneLifter('bip01 Spine2', DeResLiftVel, DeResLateralFriction, DeResLiftSoftness);

		// Turn off gravity while de-res-ing
		KSetActorGravScale(DeResGravScale);

        // Turn off collision with the world for the ragdoll.
        KSetBlockKarma(false);

        // Turn off convulsions during de-res
        skelParams = KarmaParamsSkel(KParams);
		skelParams.bKDoConvulsions = false;
    }

    AmbientSound = Sound'GeneralAmbience.Texture19';
    SoundRadius = 40.0;

	// Turn off collision when we de-res (avoids rockets etc. hitting corpse!)
	SetCollision(false, false, false);

	// Remove/disallow projectors
	Projectors.Remove(0, Projectors.Length);
	bAcceptsProjectors = false;

	// Remove shadow
	if(PlayerShadow != None)
		PlayerShadow.bShadowActive = false;

	// Remove flames
	RemoveFlamingEffects();

	// Turn off any overlays
	SetOverlayMaterial(None, 0.0f, true);

    bDeRes = true;
}

simulated function bool ShouldUseModel(string S)
{
    local int i;
    for(i=0; i<Settings.DisallowedEnemyNames.Length; i++)
    {
        if(Settings.DisallowedEnemyNames[i]~=S)
            return false;
    }
    return true;
}

simulated function ClientRestart()
{
    super.ClientRestart();
    IgnoreZChangeTicks = 1;
}

simulated function Touch(Actor Other) {
    super.Touch(Other);

    if (Other != None && Other.IsA('Teleporter'))
        IgnoreZChangeTicks = 2;
}

event UpdateEyeHeight( float DeltaTime )
{
    local vector Delta;

    if(bDeleteMe)
    {
        return;
    }

    // Both eye height algorithms only do this on a dedicated server, where this
    // runs every tick for every human player
    if ( Level.NetMode == NM_DedicatedServer )
    {
        if ( Controller == None )
            EyeHeight = 0;
        else
            Eyeheight = BaseEyeheight;
        return;
    }

    if (BS_xPlayer(Controller) == none || BS_xPlayer(Controller).bUseNewEyeHeightAlgorithm == false) {
        super.UpdateEyeHeight(DeltaTime);
        return;
    }

    if ( Controller == None )
    {
        EyeHeight = 0;
        return;
    }
    if ( bTearOff )
    {
        EyeHeight = Default.BaseEyeheight;
        bUpdateEyeHeight = false;
        return;
    }

    if (Controller.WantsSmoothedView()) {
        Delta = Location - OldLocation;

        // remove lifts from the equation.
        if (Base != none)
            Delta -= DeltaTime * Base.Velocity;

        // Step detection heuristic
        if (IgnoreZChangeTicks == 0 && Abs(Delta.Z) > DeltaTime * GroundSpeed)
            EyeHeightOffset += FClamp(Delta.Z, -MAXSTEPHEIGHT, MAXSTEPHEIGHT);
    }

    OldLocation = Location;
    OldPhysics2 = Physics;
    if (IgnoreZChangeTicks > 0) IgnoreZChangeTicks--;

    if (Controller.WantsSmoothedView())
        EyeHeightOffset += BaseEyeHeight - OldBaseEyeHeight;
    OldBaseEyeHeight = BaseEyeHeight;

    EyeHeightOffset *= Exp(-9.0 * DeltaTime);
    EyeHeight = BaseEyeHeight - EyeHeightOffset;

    Controller.AdjustView(DeltaTime);
}

function bool IsHeadshotDamageType(class<DamageType> damageType)
{
    return DamageType == class'DamTypeSniperHeadShot' || DamageType == class'DamTypeClassicHeadShot';
}

simulated function TakeDamage( int Damage, Pawn InstigatedBy, Vector Hitlocation, Vector Momentum, class<DamageType> damageType)
{
    if (IsHeadshotDamageType(damageType) && BS_xPlayer(Controller) != None)
    {
        BS_xPlayer(Controller).ClientHeadshotted();
    }
    super.TakeDamage(Damage, InstigatedBy, Hitlocation, Momentum, damageType);
}

// PUSH-GRACE: notes each push before applying it. The owning client only learns of a
// push from the server's position correction, about one round trip later, so a shot it
// fires meanwhile starts where it was before the push (see MutUTComp.IsReasonableFireStart).
// The rest is the stock body (Pawn.AddVelocity, the only other definition), inlined so
// the note costs no script call.
function AddVelocity( vector NewVelocity)
{
    if ( bIgnoreForces || (NewVelocity == vect(0,0,0)) )
        return;
    if ( Level.TimeSeconds - NewNetPushLast > PUSH_BURST_GAP ) // PUSH-GRACE
    {                                                          // PUSH-GRACE
        NewNetPushStart = Level.TimeSeconds;                   // PUSH-GRACE
        NewNetPushSpeed = 0;                                   // PUSH-GRACE
    }                                                          // PUSH-GRACE
    NewNetPushSpeed += VSize(NewVelocity);                     // PUSH-GRACE
    NewNetPushLast = Level.TimeSeconds;                        // PUSH-GRACE
    if ( (Physics == PHYS_Falling) && (AIController(Controller) != None) )
        ImpactVelocity += NewVelocity;
    if ( (Physics == PHYS_Walking)
        || (((Physics == PHYS_Ladder) || (Physics == PHYS_Spider)) && (NewVelocity.Z > Default.JumpZ)) )
        SetPhysics(PHYS_Falling);
    if ( (Velocity.Z > 380) && (NewVelocity.Z > 0) )
        NewVelocity.Z *= 0.5;
    Velocity += NewVelocity;
}

// override to fix None access
function ServerChangedWeapon(Weapon OldWeapon, Weapon NewWeapon)
{
	local float InvisTime;

	if ( bInvis )
	{
	    if ( (OldWeapon != None) && (OldWeapon.OverlayMaterial == InvisMaterial) )
		    InvisTime = OldWeapon.ClientOverlayCounter;
	    else
		    InvisTime = 20000;
	}
    if (HasUDamage() || bInvis)
        SetWeaponOverlay(None, 0.f, true);

    super(UnrealPawn).ServerChangedWeapon(OldWeapon, NewWeapon);

    if (bInvis)
        SetWeaponOverlay(InvisMaterial, InvisTime, true);
    else if (HasUDamage())
        SetWeaponOverlay(UDamageWeaponMaterial, UDamageTime - Level.TimeSeconds, false);

    // check for none here
    if(Weapon != None)
    {
        if (bBerserk)
            Weapon.StartBerserk();
        else if ( Weapon.bBerserk )
            Weapon.StopBerserk();
    }
}

simulated function Destroyed()
{
    local int i;

    if(SlopeHelper != None)
        SlopeHelper.Destroy();
    if(DeResModifier0 != None)
        Level.ObjectPool.FreeObject(DeResModifier0);
    if(DeResModifier1 != None)
        Level.ObjectPool.FreeObject(DeResModifier1);
    for(i=0; i<SkinCombiners.Length; i++)
        if(SkinCombiners[i] != None)
            Level.ObjectPool.FreeObject(SkinCombiners[i]);
    if(SkinColor != None)
        Level.ObjectPool.FreeObject(SkinColor);

    super.Destroyed();
}

// Read by the enhanced-netcode fire paths to decide whether to recompute the shot for the 3p
// crosshair, and by the engine on possession to pick the starting view.
simulated function bool PointOfView()
{
	return bBehindViewActive;
}

simulated function bool SpecialCalcView(out actor ViewActor, out vector CameraLocation, out rotator CameraRotation )
{
	local PlayerController player;

	player = PlayerController(Controller);

	// Only do this mode we have a playercontroller. 1p uses the regular nonspecial
	// calc view; it's checked first because the server calls this for every client
	// every tick.
	if( (player == None) || (player.Viewtarget != self) || !player.bBehindView )
		return false;

	// "Stock 3P": let the engine's stock CalcBehindView handle the camera.
	if( BS_xPlayer(player) != None && BS_xPlayer(player).bDisableEnhanced3P )
		return false;

	SpecialCalcBehindView(player,ViewActor,CameraLocation,CameraRotation);

	LastCameraCalcTime = Level.TimeSeconds;

	return true;
}

simulated function vector GetCameraLocationStart()
{
	return Location;
}

//copy/pasta from vehicle
simulated function SpecialCalcBehindView(PlayerController PC, out actor ViewActor, out vector CameraLocation, out rotator CameraRotation )
{
	local vector CamLookAt, HitLocation, HitNormal, OffsetVector;
	local Actor HitActor;
    local vector x, y, z;

    // Only the locally-controlled client drives its camera offset from its own Settings.
    // On the server this pawn is a remote proxy: its authoritative 3p offset arrives via
    // BS_xPlayer.ServerSetBehindView. Reading the server's own Settings object here would
    // clobber that replicated value with the wrong (server-local) offset, mirroring the
    // camera to the opposite side and throwing off server-side 3p projectile aim.
    if(Settings != None && IsLocallyControlled())
    {
        TPCamDistance = Settings.TPCamDistance;
        TPCamWorldOffset = Settings.TPCamWorldOffset;
    }

	if (DesiredTPCamDistance < TPCamDistance)
		TPCamDistance = FMax(DesiredTPCamDistance, TPCamDistance - CameraSpeed * (Level.TimeSeconds - LastCameraCalcTime));
	else if (DesiredTPCamDistance > TPCamDistance)
		TPCamDistance = FMin(DesiredTPCamDistance, TPCamDistance + CameraSpeed * (Level.TimeSeconds - LastCameraCalcTime));

    GetAxes(PC.Rotation, x, y, z);
	CamLookAt = GetCameraLocationStart() + (TPCamWorldOffset >> Rotation);

	OffsetVector = vect(0, 0, 0);
	OffsetVector.X = -1.0 * TPCamDistance;

	CameraLocation = CamLookAt + (OffsetVector >> PC.Rotation);

    // check for cam distance too big
    // 350 (not 300): max slider distance 255 plus a large world offset (e.g. X=-64)
    // can push the total past 300 legitimately, which was snapping the view to default.
    if(VSize(CameraLocation - Location) > 350.0)
    {
        // use default 3p view
        TPCamDistance = default.TPCamDistance;
        // Don't reset the server proxy's replicated offset to the default here either;
        // only the local client's own view should fall back to the default framing.
        if (IsLocallyControlled())
            TPCamWorldOffset = default.TPCamWorldOffset;

        if (DesiredTPCamDistance < TPCamDistance)
            TPCamDistance = FMax(DesiredTPCamDistance, TPCamDistance - CameraSpeed * (Level.TimeSeconds - LastCameraCalcTime));
        else if (DesiredTPCamDistance > TPCamDistance)
            TPCamDistance = FMin(DesiredTPCamDistance, TPCamDistance + CameraSpeed * (Level.TimeSeconds - LastCameraCalcTime));

        CamLookAt = GetCameraLocationStart() + (TPCamWorldOffset >> Rotation);

        OffsetVector = vect(0, 0, 0);
        OffsetVector.X = -1.0 * TPCamDistance;

        CameraLocation = CamLookAt + (OffsetVector >> PC.Rotation);
    }

	ViewActor = self;
	HitActor = Trace(HitLocation, HitNormal, CameraLocation, CamLookAt, true, vect(40, 40, 40));
	if ( HitActor != None
	     && (HitActor.bWorldGeometry || HitActor == Base || Trace(HitLocation, HitNormal, CameraLocation, CamLookAt, false, vect(40, 40, 40)) != None) )
			CameraLocation = HitLocation;

    CameraRotation = Normalize(PC.Rotation + PC.ShakeRot);
    CameraLocation = CameraLocation + PC.ShakeOffset.X * x + PC.ShakeOffset.Y * y + PC.ShakeOffset.Z * z;
}

// Helper 1: For Epic/Bright Epic. Strictly Absolute. Ignores the checkbox.
simulated function bool IsRedTeam()
{
    local int PawnTeamNum;
    PawnTeamNum = GetTeamNum();

    if (PawnTeamNum == 255)
    {
        if (Controller == None || PlayerController(Controller) == None || PlayerController(Controller) != Level.GetLocalPlayerController())
            return false; 
        return true;  
    }
    return (PawnTeamNum == 0); 
}

// Helper 2: For UTComp Style. Relational. Obeys the "Enemy Based" checkbox.
simulated function bool IsTeammate()
{
    local int LocalPlayerTeamNum, PawnTeamNum;
    local Pawn P;

    if (Settings == None) return true;
    if (LocalPC == None) LocalPC = Level.GetLocalPlayerController();
    if (LocalPC == None) return true;

    LocalPlayerTeamNum = LocalPC.GetTeamNum();
    PawnTeamNum = GetTeamNum();

    if (PawnTeamNum == 255)
    {
        if (Controller == None || PlayerController(Controller) == None || PlayerController(Controller) != LocalPC)
            return false; // Treat as Enemy
        return true;  // Treat as Teammate
    }

    P = Pawn(LocalPC.ViewTarget);
    if (LocalPC.PlayerReplicationInfo != None && LocalPC.PlayerReplicationInfo.bOnlySpectator && P != None)
        LocalPlayerTeamNum = P.GetTeamNum();

    if (Settings.bEnemyBasedSkins)
        return (PawnTeamNum == LocalPlayerTeamNum); // Enemy-Based: True if Teammate
    else
        return (PawnTeamNum == 0); // Absolute fallback: True if Red
}


simulated function byte GetDefaultEpicColorMode()
{
    if(IsRedTeam()) return 1; // Always Red
    return 2;                 // Always Blue
}

simulated function byte GetDefaultBrightColorMode()
{
    if(IsRedTeam()) return 5; // Always Brighter Red
    return 6;                 // Always Brighter Blue
}

// Terrain dodging
function bool Dodge(eDoubleClickDir DoubleClickMove)
{
    local vector X, Y, Z, Dir, Cross, TraceDir;
    local vector TraceStart, TraceEnd, HitLocation, HitNormal;
    local Actor HitActor;
    local EPhysics SavedPhysics;
    local bool bDidDodge;

    if (RepInfo == None)
    {
        foreach DynamicActors(class'UTComp_ServerReplicationInfo', RepInfo)
            break;
    }

    // Apply custom terrain logic when falling (sliding off steep slopes)
    if (RepInfo != None && RepInfo.bAllowTerrainDodge && Physics == PHYS_Falling)
    {
        GetAxes(Rotation, X, Y, Z);
        
        // Determine the dodge direction and cast the trace in the opposite direction
        if (DoubleClickMove == DCLICK_Forward) { Dir = X; Cross = Y; TraceDir = -X; }
        else if (DoubleClickMove == DCLICK_Back) { Dir = -X; Cross = Y; TraceDir = X; }
        else if (DoubleClickMove == DCLICK_Left) { Dir = -Y; Cross = X; TraceDir = Y; }
        else if (DoubleClickMove == DCLICK_Right) { Dir = Y; Cross = X; TraceDir = -Y; }

        if (AIController(Controller) != None)
            Cross = vect(0,0,0);

        // Trace horizontally from the feet
        TraceStart = Location - vect(0,0,1) * (CollisionHeight - 4.0); 
        TraceEnd = TraceStart + TraceDir * (CollisionRadius + 32.0);

        // false = ignore actors, only trace world geometry (Terrain)
        HitActor = Trace(HitLocation, HitNormal, TraceEnd, TraceStart, false);

        // If we hit terrain, verify the angle opposes the dodge direction.
        // (Dir Dot HitNormal > 0 ensures we are dodging away from the slope's face)
        if (HitActor != None && HitActor.IsA('TerrainInfo') && (Dir Dot HitNormal) > 0)
        {
            SavedPhysics = Physics;
            SetPhysics(PHYS_Falling);
            
            bDidDodge = PerformDodge(DoubleClickMove, Dir, Cross);

            // Restore physics state if the dodge failed or didn't lift us
            if (!bDidDodge || Physics == PHYS_Walking)
                SetPhysics(SavedPhysics);

            if (bDidDodge)
                ResetAirJumpsForMultiDodge();

            return bDidDodge;
        }
    }

    bDidDodge = Super.Dodge(DoubleClickMove);
    if (bDidDodge)
        ResetAirJumpsForMultiDodge();

    return bDidDodge;
}

// Refill air-jumps after a dodge so a multi-dodging player can chain jumps between
// dodges. Done here (inside ProcessMove) so client and server reset at the same point in
// the move - resetting from PlayerTick desynced online. Gate on the stable replicated
// config, not the per-fall MultiDodgesRemaining counter which can differ across sides.
function ResetAirJumpsForMultiDodge()
{
    if (RepInfo != None && RepInfo.MaxMultiDodges > 0)
        MultiJumpRemaining = MaxMultiJump;
}

// A pawn being spawned (no Controller yet) is refused wherever it overlaps another pawn.
// UTComp_ONSPlayerReplicationInfo.TrySpawnAtVehicle sets SpawnVehicleTeam on the class default
// around one restart, as a last resort when every start near the clicked vehicle is blocked:
// vehicles of that team then don't block, and the player spawns inside one.
event bool EncroachingOn(Actor Other)
{
    if (SpawnVehicleTeam != 255 && Controller == None && Vehicle(Other) != None && Vehicle(Other).Team == SpawnVehicleTeam)
        return false;
    return Super.EncroachingOn(Other);
}

function PossessedBy(Controller C)
{
    Super.PossessedBy(C);
    // Bots navigate with NotifyHitWall, which bDirectHitWall bypasses
    bDirectHitWall = PlayerController(C) != None;
}

// Players only get HitWall with bDirectHitWall: Controller.MinHitWall is -1, so the
// native processHitWall returns before the event. Sliding on something too steep to
// walk on, queue ApplySlopeClearance for the end of this physics step.
event HitWall(vector HitNormal, actor Wall)
{
    local Actor A;
    local int i;

    if (Physics != PHYS_Falling || Wall == None || !Wall.bWorldGeometry
        || RepInfo == None || RepInfo.SlopeClearance <= 0)
        return;

    if (SlopeHelper == None)
    {
        SlopeHelper = Spawn(class'UTComp_SlopeClearance', self);
        if (SlopeHelper == None)
            return;
    }

    // Once per step: the engine pops one PendingTouch at the end of each physics step
    for (A = PendingTouch; A != None && A != SlopeHelper && i < 8; A = A.PendingTouch)
        i++;
    if (A == SlopeHelper)
        SlopeNormal += HitNormal;
    else
    {
        SlopeNormal = HitNormal;
        SlopeHelper.PendingTouch = PendingTouch;
        PendingTouch = SlopeHelper;
    }
}

// MoveActor stops 2 uu short along the move, so a slide leaves a gap of about
// 2.5 * sin(approach angle). physFalling makes Velocity parallel to the slope after
// each hit and only a frame of gravity points the next move back in, so at high fps
// the gap shrinks to float rounding and the next trace starts inside: BSP and meshes
// then block every move, terrain lets the pawn fall through. Restoring a fixed gap
// leaves Velocity alone, so gravity brings the pawn back at an angle that doesn't
// depend on fps, like a spectator's MoveSmooth. Called by UTComp_SlopeClearance.
function ApplySlopeClearance()
{
    local vector N, Dir, Start, HitLocation, HitNormal, Extent;
    local float Gap;

    N = Normal(SlopeNormal);
    SlopeNormal = vect(0,0,0);
    if (Physics != PHYS_Falling || N == vect(0,0,0) || RepInfo == None)
        return;

    Extent.X = CollisionRadius;
    Extent.Y = CollisionRadius;
    Extent.Z = CollisionHeight;
    // Over a 5 uu trace BSP, meshes and terrain all pull their hit back exactly 0.5 uu,
    // so starting 2.5 uu out the gap is Dist - 2 (and -2 means the start is obstructed)
    Start = Location + 2.5 * N;
    if (Trace(HitLocation, HitNormal, Location - 2.5 * N, Start, false, Extent) == None)
        return;
    Gap = ((Start - HitLocation) Dot N) - 2.0;
    if (Gap <= -2.0 || Gap >= RepInfo.SlopeClearance)
        return;

    // Never push up: along the normal, every step spent moving into the slope lifted
    // the pawn, ratcheting it up the slope at high fps. Pushed sideways, moving back in
    // only undoes the push and falling back lands lower. A ditch has no sideways out.
    Dir = N;
    if (Dir.Z > 0)
    {
        Dir.Z = 0;
        Dir = Normal(Dir);
    }
    if ((Dir Dot N) >= 0.5)
        Move(((RepInfo.SlopeClearance - Gap) / (Dir Dot N)) * Dir);
}

defaultproperties
{
    SpawnVehicleTeam=255
    bAlwaysRelevant=True
    BrightSkinColors(0)=(A=255)
    BrightSkinColors(1)=(R=200,A=255)
    BrightSkinColors(2)=(B=200,G=64,R=50,A=255)
    BrightSkinColors(3)=(B=200,G=64,R=200,A=255)
    BrightSkinColors(4)=(A=255)
    BrightSkinColors(5)=(R=200,A=255)
    BrightSkinColors(6)=(B=200,G=64,R=50,A=255)
    BrightSkinColors(7)=(B=200,G=64,R=200,A=255)
    ShieldColor=(G=65,R=105)
    LinkColor=(G=100)
    shockcolor=(B=80,R=80)
    lgcolor=(B=80,G=40,R=40)
    beffectscleared=True

    MultiDodgesRemaining=0
    OldPawnTeam=255
    OldLocalPCTeam=255

    DeResMatColored0=FinalBlend'WSUTComp.Shaders.DeRezFinalBody'
    DeResMatColored1=FinalBlend'WSUTComp.Shaders.DeRezFinalHead'

    // fixes for 3p view aiming
    CameraSpeed=5.0
    // Matches the stock engine behind-view distance: PlayerController.CameraDist (9.0)
    // * xPawn.CollisionRadius (25.0) = 225. Stays under the 350 "too big" fallback below.
    TPCamDistance=225.000000
    //TPCamWorldOffset=(X=50.0,Z=50.000000)
    TPCamWorldOffset=(X=-35,Y=0.0,Z=38.000000)
    bSpecialCalcView=true

    // The owning client's pawn never gets PossessedBy, so players are the default
    bDirectHitWall=true
}

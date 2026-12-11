// ONSPlus: Coded by Shambler (Shambler__@Hotmail.com or Shambler@OldUnreal.com , ICQ:108730864)
Class UTComp_TabOnslaughtMap extends UT2k4Tab_OnslaughtMap
	dependson(UTComp_ONSPlayerReplicationInfo);

var actor SelectedSpawn;
var float LastVInfoUpdate;

// Spawn click on a vehicle: the map stays open until the server answers (ClientVehicleSpawnResult)
var bool bAwaitingVehicleSpawn;
var float VehicleSpawnClickTime;
var string VehicleSpawnFailText;
var float VehicleSpawnFailTimeLeft;
var localized string VehicleSpawnFailTitle;
var localized string VehicleSpawnFailHints[4]; // by EVehicleSpawnResult

event Opened(GUIComponent Sender)
{
	Super.Opened(Sender);

	bAwaitingVehicleSpawn = False;
	VehicleSpawnFailTimeLeft = 0;
}

// Why make it so difficult to change the colour of a font...*grumbles*
function InitComponent(GUIController MyController, GUIComponent MyOwner)
{
	//MyController.RegisterStyle(class'ONSPlusSTY_GUI_SYS_IS_SHIT');

	Super.InitComponent(MyController, MyOwner);
}

function bool InternalOnPreDraw(Canvas C)
{
	local UTComp_ONSHudOnslaught ONSHUD;
	local actor TempSelectedSpawn;

    local plane ColorModulate;

    ColorModulate = C.ColorModulate;

	ONSHUD = UTComp_ONSHudOnslaught(PlayerOwner().myHud);
    if(ONSHUD == None)
        return false;

	TempSelectedSpawn = ONSHUD.LocateSpawnArea(Controller.MouseX - OnslaughtMapCenterX + 3.5, Controller.MouseY - OnslaughtMapCenterY + 3.5, OnslaughtMapRadius);

	if (TempSelectedSpawn == none || (ONSPowerCore(TempSelectedSpawn) != none
		&& (ONSPowerCore(TempSelectedSpawn).CoreStage == 255 || ONSPowerCore(TempSelectedSpawn).PowerLinks.Length == 0)))
	{
		l_HintText.Caption = "";
		l_HelpText.Caption = "";
		i_HintImage.Image = None;

		l_TeamText.SetVisibility(True);
	}
	else
	{
		l_TeamText.SetVisibility(False);

		if (ONSPowerCore(TempSelectedSpawn) != none)
		{
			if (ONSPowerCore(TempSelectedSpawn).bUnderAttack || (ONSPowerCore(TempSelectedSpawn).CoreStage == 0 && ONSPowerCore(TempSelectedSpawn).bSevered))
			{
				DrawAttackHint();
			}
			else if (PRI != none && TempSelectedSpawn == PRI.StartCore)
			{
				DrawSpawnHint();
			}
			else if (ONSPowerCore(TempSelectedSpawn).bFinalCore)
			{
				if (PlayerOwner() != none && PlayerOwner().PlayerReplicationInfo != none && PlayerOwner().PlayerReplicationInfo.Team != none &&
					ONSPowerCore(TempSelectedSpawn).DefenderTeamIndex == PlayerOwner().PlayerReplicationInfo.Team.TeamIndex)
				{
					DrawCoreHint(True);
				}
				else
				{
					DrawCoreHint(False);
				}
			}
			else
			{
				DrawNodeHint(ONSHUD, ONSPowerCore(TempSelectedSpawn));
			}
		}
		else if (ONSVehicleFactory(TempSelectedSpawn) != none && PRI != none && UTComp_ONSPlayerReplicationInfo(PRI) != none)
		{
			DrawVehicleFactoryHint(UTComp_ONSPlayerReplicationInfo(PRI), ONSVehicleFactory(TempSelectedSpawn), ONSHUD);
		}
	}

	// Answer to a vehicle spawn click: close once spawned (from Timer, not while drawing),
	// otherwise show why for a few seconds and stay open so the player can pick again
	if (bAwaitingVehicleSpawn && UTComp_ONSPlayerReplicationInfo(PRI) != None
		&& UTComp_ONSPlayerReplicationInfo(PRI).VehicleSpawnResultTime >= VehicleSpawnClickTime)
	{
		bAwaitingVehicleSpawn = False;

		if (UTComp_ONSPlayerReplicationInfo(PRI).VehicleSpawnResult == VSR_Accepted)
			SetTimer(0.01, False);
		else
		{
			VehicleSpawnFailText = VehicleSpawnFailHints[UTComp_ONSPlayerReplicationInfo(PRI).VehicleSpawnResult];
			VehicleSpawnFailTimeLeft = 4.0;
		}
	}

	if (VehicleSpawnFailTimeLeft > 0)
	{
		VehicleSpawnFailTimeLeft -= Controller.RenderDelta;

		l_TeamText.SetVisibility(False);
		l_HelpText.Caption = VehicleSpawnFailTitle;
		l_HintText.Caption = VehicleSpawnFailText;
		i_HintImage.Image = None;
	}

    C.ColorModulate = ColorModulate;

	return false;
}

function DrawVehicleFactoryHint(UTComp_ONSPlayerReplicationInfo OPPRI, ONSVehicleFactory Factory, optional UTComp_ONSHudOnslaught OwnerHUD)
{
	local int i;
	local color TempColour;

	for (i=0; i<OPPRI.ClientVSpawnList.Length; i++)
	{
		if (Factory == OPPRI.ClientVSpawnList[i].Factory)
		{
			l_HintText.Caption = "Click to spawn near this vehicle";
			l_HelpText.Caption = OPPRI.ClientVSpawnList[i].VehicleClass.default.VehicleNameString;
			i_HintImage.Image = None;

			if (OwnerHUD != none)
				OwnerHUD.SetRadarVehicleData(OPPRI.ClientVSpawnList[i].VehicleClass, TempColour);

			TempColour.A = 255;

            /*
            disabled for now, this messes up the ESC -> scoreboard
            if  you hover over colored dot, scoreboard text was colored too!
            if(l_HelpText.Style != None)
            {
                l_HelpText.Style.FontColors[0] = TempColour;
                l_HelpText.Style.FontColors[1] = TempColour;
                l_HelpText.Style.FontColors[2] = TempColour;
                l_HelpText.Style.FontColors[3] = TempColour;
                l_HelpText.Style.FontColors[4] = TempColour;
            }
            */

			break;
		}
	}
}

function PostDrawHintText(canvas C)
{
    /*
    disabled for now, this messes up the ESC -> scoreboard
    if(l_HelpText.Style != None)
    {
        l_HelpText.Style.FontColors[0] = l_HelpText.Style.default.FontColors[0];
        l_HelpText.Style.FontColors[1] = l_HelpText.Style.default.FontColors[1];
        l_HelpText.Style.FontColors[2] = l_HelpText.Style.default.FontColors[2];
        l_HelpText.Style.FontColors[3] = l_HelpText.Style.default.FontColors[3];
        l_HelpText.Style.FontColors[4] = l_HelpText.Style.default.FontColors[4];
    }
    */

	Super.OnRendered(C);

}

// Left Click, Overrides normal spawn selection for clicking nodes
function bool SpawnClick(GUIComponent Sender)
{
	local PlayerController PC;

	if (bInit || PRI == None || UTComp_ONSPlayerReplicationInfo(PRI) == none || PRI.bOnlySpectator)
		return true;

	PC = PlayerOwner();
	SetSelectedSpawn();

	if (SelectedSpawn == none)
		return True;

	if (bNodeTeleporting)
	{
		if (SelectedSpawn != None)
		{
			Controller.CloseMenu(false);
			UTComp_ONSPlayerReplicationInfo(PRI).ONSPlusTeleportTo(SelectedSpawn);
		}
	}
	else if (ONSVehicleFactory(SelectedSpawn) != None)
	{
		// Stays open until the server answers; InternalOnPreDraw closes it or shows why not
		VehicleSpawnClickTime = PC.Level.TimeSeconds;
		bAwaitingVehicleSpawn = True;
		VehicleSpawnFailTimeLeft = 0;
		UTComp_ONSPlayerReplicationInfo(PRI).ONSPlusSetStartCore(SelectedSpawn, true, PC);
	}
	else
	{
		Controller.CloseMenu(false);
		UTComp_ONSPlayerReplicationInfo(PRI).ONSPlusSetStartCore(SelectedSpawn, true, PC);
	}
}

// Closes the map after a vehicle spawn click succeeded (replaces the stock Timer, which nothing
// in this tab starts)
function Timer()
{
	Controller.CloseMenu(false);
}

// Right click
function bool SelectClick(GUIComponent Sender)
{
	local PlayerController PC;

	if (bInit || PRI == None || UTComp_ONSPlayerReplicationInfo(PRI) == none || PRI.bOnlySpectator)
		return true;

	PC = PlayerOwner();
	SetSelectedSpawn(True);

	if (SelectedSpawn == none || ONSPowerCore(SelectedSpawn) == none)
		return True;

	if (SelectedSpawn == UTComp_ONSPlayerReplicationInfo(PRI).StartSpawn)
		UTComp_ONSPlayerReplicationInfo(PRI).ONSPlusSetStartCore(None, false);
	else if (ONSPowerCore(SelectedSpawn) != none)
		UTComp_ONSPlayerReplicationInfo(PRI).ONSPlusSetStartCore(ONSPowerCore(SelectedSpawn), false);
}

function SetSelectedSpawn(optional bool bPowerCoreOnly)
{
	local actor Spawn;

	if (bPowerCoreOnly)
		Spawn = UTComp_ONSHudOnslaught(PlayerOwner().myHUD).LocatePowerCore(Controller.MouseX - OnslaughtMapCenterX + 3.5, Controller.MouseY - OnslaughtMapCenterY + 3.5, OnslaughtMapRadius);
	else
		Spawn = UTComp_ONSHudOnslaught(PlayerOwner().myHUD).LocateSpawnArea(Controller.MouseX - OnslaughtMapCenterX + 3.5, Controller.MouseY - OnslaughtMapCenterY + 3.5, OnslaughtMapRadius);

	if (ValidSpawnArea(Spawn))
		SelectedSpawn = Spawn;
	else
		SelectedSpawn = None;
}

function bool ValidSpawnArea(actor SpawnArea)
{
	if (SpawnArea == none)
		return false;

	if (ONSVehicleFactory(SpawnArea) != none)
		return true;

	if (ONSPowerCore(SpawnArea) != none && ONSPowerCore(SpawnArea).DefenderTeamIndex == PRI.Team.TeamIndex && ONSPowerCore(SpawnArea).CoreStage == 0
		&& (!ONSPowerCore(SpawnArea).bUnderAttack || ONSPowerCore(SpawnArea).bFinalCore) && ONSPowerCore(SpawnArea).PowerLinks.Length > 0)
		return true;

	return false;
}

function Free()
{
	Super.Free();

	SelectedSpawn = None;
}

function LevelChanged()
{
	Super.LevelChanged();

	SelectedSpawn = None;
}

function bool DrawMap(Canvas C)
{
	local ONSPowerCore Core;
	local UTComp_ONSHudOnslaught ONSHUD;
	local float HS;

	// Request an update of the vehicle info, only happens here (for efficiency)
	if (PlayerOwner().Level.TimeSeconds - LastVInfoUpdate > 3.0)
	{
		LastVInfoUpdate = PlayerOwner().Level.TimeSeconds;

		//if (ONSPlusxPlayer(PlayerOwner()) != none && !ONSPlusxPlayer(PlayerOwner()).bDebugFreezeRadar)
        BS_xPlayer(PlayerOwner()).GetVInfoUpdate();
	}

	if (PRI != None)
		Core = PRI.StartCore;

	ONSHUD = UTComp_ONSHudOnslaught(PlayerOwner().myHud);
	HS = ONSHUD.HudScale;
	ONSHUD.HudScale = 1.0;
	//ONSHUD.ONSPlusDrawRadarMap(C, OnslaughtMapCenterX, OnslaughtMapCenterY, OnslaughtMapRadius, false, true);
	ONSHUD.UTComp_DrawRadarMap(C, OnslaughtMapCenterX, OnslaughtMapCenterY, OnslaughtMapRadius, false, true);
	ONSHUD.HudScale = HS;

	if (Core != None)
		ONSHUD.DrawSpawnIcon(C, Core.HUDLocation, Core.bFinalCore, ONSHUD.IconScale, ONSHUD.HUDScale);

	return true;
}

defaultproperties
{
	VehicleSpawnFailTitle="Can't spawn at this vehicle"
	VehicleSpawnFailHints(1)="It has been taken or destroyed. Choose another spawn point."
	VehicleSpawnFailHints(2)="Its node is under attack. Choose another spawn point."
	VehicleSpawnFailHints(3)="Every spawn point near it is blocked. Choose another spawn point."

	Begin Object Class=GUILabel Name=HelpText
		TextAlign=TXTA_Left
		TextColor=(B=255,G=255,R=255)
		Caption=""
		StyleName="TextLabel"
        ShadowOffsetX=1
        ShadowOffsetY=1
		WinWidth=0.274188
		WinLeft=0.719388
		WinTop=0.035141
		bBoundToParent=false
		bScaleToParent=false
		OnRendered=PostDrawHintText
	End Object
	l_HelpText=HelpText
}
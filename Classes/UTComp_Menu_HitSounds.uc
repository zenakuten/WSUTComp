

class UTComp_Menu_HitSounds extends UTComp_Menu_MainMenu;

var automated GUISlider sl_Volume;
var automated GUISlider sl_Pitch;

var automated wsCheckBox ch_CPMAStyle;
var automated wsCheckBox ch_EnableHitSounds;
var automated wsCheckBox ch_EnableHeadshotSound;
var automated wsCheckBox ch_HitMismatchSound;

var automated wsGUIComboBox co_EnemySound;
var automated wsGUIComboBox co_FriendlySound;

var automated GUILabel l_Volume;
var automated GUILabel l_Pitch;
var automated GUILabel l_EnemySound;
var automated GUILabel l_FriendlySound;


function InitComponent(GUIController MyController, GUIComponent MyOwner)
{
    super.InitComponent(MyController,MyOwner);

    sl_Volume.Value=Settings.HitSoundVolume;
    sl_Pitch.Value=Settings.CPMAPitchModifier;

    ch_CPMAStyle.Checked(Settings.bCPMAStyleHitsounds);
    ch_EnableHitSounds.Checked(Settings.bEnableHitSounds);
    ch_EnableHeadshotSound.Checked(Settings.bHeadshotSound);
    ch_HitMismatchSound.Checked(Settings.bHitMismatchSound);

    co_EnemySound.AddItem((Settings.EnemySound));
    co_FriendlySound.AddItem((Settings.FriendlySound));

    DisableStuff();
}

function DisableStuff()
{
    local UTComp_ServerReplicationInfo RepInfo;

    foreach PlayerOwner().DynamicActors(class'UTComp_ServerReplicationInfo', RepInfo)
        break;

    if(!ch_EnableHitSounds.IsChecked() || (RepInfo!=None && RepInfo.EnableHitSoundsMode==0))
    {
        sl_volume.DisableMe();
        sl_Pitch.DisableMe();
        co_EnemySound.DisableMe();
        co_FriendlySound.DisableMe();
        ch_CPMAStyle.DisableMe();
    }
    else
    {
        sl_volume.EnableMe();
        if(ch_CPMAStyle.IsChecked())
        {
            sl_Pitch.EnableMe();
        }
        else
        {
            sl_Pitch.DisableMe();
        }
        co_EnemySound.EnableMe();
        co_FriendlySound.EnableMe();
        ch_CPMAStyle.EnableMe();
    }

    // Hit Mismatch Sound plays only with hit sounds on (see BS_xPlayer.ClientHitMismatch), and
    // compares the enhanced netcode's client and server hits, so it does nothing without it
    if(!ch_EnableHitSounds.IsChecked() || (RepInfo!=None && (RepInfo.EnableHitSoundsMode==0 || !RepInfo.bEnableEnhancedNetCode))
        || !Settings.bEnableEnhancedNetCode)
        ch_HitMismatchSound.DisableMe();
    else
        ch_HitMismatchSound.EnableMe();
}

function InternalOnChange( GUIComponent C )
{
    switch(C)
    {
        case ch_EnableHitSounds: Settings.bEnableHitSounds=ch_enableHitSounds.IsChecked(); break;
        case sl_Volume:  Settings.HitSoundVolume=sl_Volume.Value; break;
        case sl_Pitch:  Settings.CPMAPitchModifier=sl_Pitch.Value; break;
        case co_EnemySound:  Settings.EnemySound=co_EnemySound.GetText(); break;
        case co_FriendlySound:  Settings.FriendlySound=co_FriendlySound.GetText(); break;
        case ch_CPMAStyle:   Settings.bCPMAStyleHitSounds=ch_CPMAStyle.IsChecked(); break;
        case ch_EnableHeadshotSound: Settings.bHeadshotSound=ch_EnableHeadshotSound.IsChecked(); break;
        case ch_HitMismatchSound: Settings.bHitMismatchSound=ch_HitMismatchSound.IsChecked(); break;
    }
    MarkConfigDirty(class'BS_xPlayer');
    SaveSettings();
    DisableStuff();
}

function bool InternalOnKeyEvent(out byte Key, out byte State, float delta)
{
    if (Key == 0x1B)
        return false;
    Settings.EnemySound=co_EnemySound.GetText();
    Settings.FriendlySound=co_FriendlySound.GetText();
    BS_xPlayer(PlayerOwner()).LoadedFriendlySound = None;
    BS_xPlayer(PlayerOwner()).LoadedEnemySound = none;
    SaveSettings();
    MarkConfigDirty(class'BS_xPlayer');

    return true;
}

defaultproperties
{
    ActiveMenuButton=4
     Begin Object Class=wsGUISlider Name=HitSoundVolume
         MaxValue=4.000000
         WinTop=0.380000
         WinLeft=0.250000
         WinWidth=0.500000
         OnClick=HitSoundVolume.InternalOnClick
         OnMousePressed=HitSoundVolume.InternalOnMousePressed
         OnMouseRelease=HitSoundVolume.InternalOnMouseRelease
         OnChange=UTComp_Menu_HitSounds.InternalOnChange
         OnKeyEvent=HitSoundVolume.InternalOnKeyEvent
         OnCapturedMouseMove=HitSoundVolume.InternalCapturedMouseMove
     End Object
     sl_Volume=wsGUISlider'UTComp_Menu_HitSounds.HitSoundVolume'

     Begin Object Class=wsGUISlider Name=PitchMod
         MinValue=1.000000
         MaxValue=3.000000
         Value=1.000000
         WinTop=0.530000
         WinLeft=0.250000
         WinWidth=0.500000
         OnClick=PitchMod.InternalOnClick
         OnMousePressed=PitchMod.InternalOnMousePressed
         OnMouseRelease=PitchMod.InternalOnMouseRelease
         OnChange=UTComp_Menu_HitSounds.InternalOnChange
         OnKeyEvent=PitchMod.InternalOnKeyEvent
         OnCapturedMouseMove=PitchMod.InternalCapturedMouseMove
     End Object
     sl_Pitch=wsGUISlider'UTComp_Menu_HitSounds.PitchMod'

     Begin Object Class=wsCheckBox Name=CPMAstyle
         Caption="CPMA Style Hitsounds"
         OnCreateComponent=CPMAstyle.InternalOnCreateComponent
         WinTop=0.430000
         WinLeft=0.250000
         OnChange=UTComp_Menu_HitSounds.InternalOnChange
     End Object
     ch_CPMAStyle=wsCheckBox'UTComp_Menu_HitSounds.CPMAstyle'

     Begin Object Class=wsCheckBox Name=EnableHit
         Caption="Enable Hitsounds"
         OnCreateComponent=CPMAstyle.InternalOnCreateComponent
         WinTop=0.300000
         WinLeft=0.250000
         OnChange=UTComp_Menu_HitSounds.InternalOnChange
     End Object
     ch_EnableHitSounds=wsCheckBox'UTComp_Menu_HitSounds.EnableHit'

     Begin Object Class=wsGUIComboBox Name=EnemySound
         WinTop=0.594000
         WinLeft=0.412500
         WinWidth=0.340000
         WinHeight=0.030000
         OnChange=UTComp_Menu_HitSounds.InternalOnChange
         OnKeyEvent=UTComp_Menu_HitSounds.InternalOnKeyEvent
     End Object
     co_EnemySound=wsGUIComboBox'UTComp_Menu_HitSounds.EnemySound'

     Begin Object Class=wsGUIComboBox Name=TeammateSound
         WinTop=0.644000
         WinLeft=0.412500
         WinWidth=0.340000
         WinHeight=0.030000
         OnChange=UTComp_Menu_HitSounds.InternalOnChange
         OnKeyEvent=UTComp_Menu_HitSounds.InternalOnKeyEvent
     End Object
     co_FriendlySound=wsGUIComboBox'UTComp_Menu_HitSounds.TeammateSound'

     Begin Object Class=GUILabel Name=VolumeLabel
         Caption="Hitsound Volume"
         TextColor=(B=255,G=255,R=0)
         WinTop=0.330000
         WinLeft=0.250000
     End Object
     l_Volume=GUILabel'UTComp_Menu_HitSounds.VolumeLabel'

     Begin Object Class=GUILabel Name=PitchLabel
         Caption="CPMA Pitch Modifier"
         TextColor=(B=255,G=255,R=0)
         WinTop=0.480000
         WinLeft=0.250000
     End Object
     l_Pitch=GUILabel'UTComp_Menu_HitSounds.PitchLabel'

     Begin Object Class=GUILabel Name=EnemySoundLabel
         Caption="Enemy Sound"
         TextColor=(B=255,G=255,R=255)
         WinTop=0.580000
         WinLeft=0.250000
     End Object
     l_EnemySound=GUILabel'UTComp_Menu_HitSounds.EnemySoundLabel'

     Begin Object Class=GUILabel Name=FriendlySoundLabel
         Caption="Team Sound"
         TextColor=(B=255,G=255,R=255)
         WinTop=0.630000
         WinLeft=0.250000
     End Object
     l_FriendlySound=GUILabel'UTComp_Menu_HitSounds.FriendlySoundLabel'

     Begin Object Class=wsCheckBox Name=HeadshottedSound
         Caption="Play sound when you are headshotted"
         OnCreateComponent=HeadshottedSound.InternalOnCreateComponent
         WinTop=0.700000
         WinLeft=0.250000
         OnChange=UTComp_Menu_HitSounds.InternalOnChange
     End Object
     ch_EnableHeadshotSound=wsCheckBox'UTComp_Menu_HitSounds.HeadshottedSound'

     Begin Object Class=wsCheckBox Name=HitMismatchSound
         Caption="Hit Mismatch Sound"
         Hint="Plays a sound when the server and your client disagree on a hit (shock beam, lightning gun, sniper, link beam; enhanced netcode only)"
         OnCreateComponent=HitMismatchSound.InternalOnCreateComponent
         WinTop=0.750000
         WinLeft=0.250000
         OnChange=UTComp_Menu_HitSounds.InternalOnChange
     End Object
     ch_HitMismatchSound=wsCheckBox'UTComp_Menu_HitSounds.HitMismatchSound'
}

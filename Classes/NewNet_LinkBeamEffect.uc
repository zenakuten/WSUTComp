// LINK-BEAM-LOCAL: the NewNet link beam. Other players see it as the stock beam. On its
// owner's client the server's copy arrives a round trip late and can't be removed there,
// so it hides itself and goes idle: NewNet_LinkFire draws a local beam on that client
// instead, from the frame fire is pressed to the frame it is released, and copies the
// link state (Links, LinkColor, LinkedPawn) from this hidden copy.
class NewNet_LinkBeamEffect extends LinkBeamEffect;

var bool bOwnerCopy; // client: the server's copy of the local player's own beam, hidden
var bool bStale;     // client: an owner copy from an earlier press, still on its way out

simulated function PostNetBeginPlay()
{
    Super.PostNetBeginPlay();

    if(Role < ROLE_Authority)
    {
        if(Instigator == None)
            bNetNotify = true; // decide when Instigator arrives, see PostNetReceive
        else if(Instigator.IsLocallyControlled())
            MakeOwnerCopy();
    }
}

simulated event PostNetReceive()
{
    if(Instigator != None)
    {
        bNetNotify = false;
        if(Instigator.IsLocallyControlled())
            MakeOwnerCopy();
    }
}

// Not drawn, no light, and its Tick (which spawns sparks, child beams and the muzzle
// flash) doesn't run. Replicated link state still arrives.
simulated function MakeOwnerCopy()
{
    local int c;

    // Only when Instigator came late: Tick may already have spawned these
    if(Sparks != None)
        Sparks.Destroy();
    if(MuzFlash != None)
        MuzFlash.Destroy();
    if(ProtSphere != None)
        ProtSphere.Destroy();
    for(c=0; c<MAX_CHILDREN; c++)
        if(Child[c] != None)
            Child[c].Destroy();

    bOwnerCopy = true;
    bHidden = true;
    bDynamicLight = false;
    LightType = LT_None;
    LightBrightness = 0; // LightType is replicated; this keeps it dark if the server resends it
    Disable('Tick');
}

defaultproperties
{
}

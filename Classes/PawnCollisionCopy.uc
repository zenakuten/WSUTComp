
//-----------------------------------------------------------
//   This class acts simulated collision for the copied
//   pawn, for use in lag compensated firing.
//   This is used mostly so we don't have to worry about screwing
//   with the physics of the actual pawn when moving about.
//
//
//  *    IF YOU AREN'T DOING A TRACE ON THIS COPY,
//   MAKE ABSOLUTELY SURE ITS COLLISION IS TURNED OFF */
//-----------------------------------------------------------
class PawnCollisionCopy extends Actor;

var PawnCollisionCopy Next;

var float CrouchHeight;
var float CrouchRadius;

var MutUTComp M;

var Pawn CopiedPawn;
var bool bNormalDestroy;

struct PawnHistoryElement
{
    var vector Location;
    var rotator Rotation;
    var bool bCrouched;
    var float TimeStamp;
//    var EPhysics Physics;
};

var array<PawnHistoryElement> PawnHistory;

// Entries before HistoryStart are outdated. They're removed in batches, because
// removing from the front of PawnHistory moves the whole history (and often
// reallocates it twice) every tick. A batch of 64 would add reallocations for
// histories under ~85 entries.
var int HistoryStart;
const HISTORY_REMOVE_BATCH = 32;

//Furthest we will allow backtracking
var float MAX_HISTORY_LENGTH;

var bool bCrouched;

// Set by TimeTravelPawn: where this copy goes for the current time travel. Place
// moves it there with collision on, via PlaceNear once a trace can reach it.
var bool bPendingPlace;
var vector PendingLocation;
var rotator PendingRotation;
var bool bPendingRotation;

// NATIVE-COPY-TRACE: a plain cylinder (no mesh), so NativeTrace can test it where it
// would be placed without moving it or turning its collision on. Set by SetPawn.
var bool bNativeTrace;

// MESH-CULL: a copy without cylinder collision (a vehicle's mesh) is only placed for a
// trace that passes within this distance of its origin. Set by SetPawn from the mesh's
// bounding sphere with a wide margin; 0 places it for every trace (the old behaviour).
var float MeshReach;


function PostBeginPlay()
{
    super.PostBeginPlay();
    if(M==None)
        foreach DynamicActors(class'MutUTComp', M)
            break;

    if(M != None)
    {
        MAX_HISTORY_LENGTH = M.PawnCollisionHistoryLength;
    }
}

/* Set up the collision properties of our copy */
function SetPawn(Pawn Other)
{
    if(Level.NetMode == NM_Client)
        Warn("Client should never have a collision copy");

    if(Other == none)
    {
        Warn("PawnCopy spawned without proper Other");
        //  Destroy();
        return;
    }
 //   if(CopiedPawn==None)
    // A copy that switches between a driver and their vehicle starts its history
    // over: the old pawn's positions are not where the new one was. Until there is
    // new history, TimeTravelPawn puts the copy on the pawn itself.
    if(CopiedPawn != Other)
    {
        PawnHistory.Length = 0;
        HistoryStart = 0;
    }
    CopiedPawn=Other;

    if(M==None)
        foreach DynamicActors(class'MutUTComp', M)
            break;
    CrouchHeight=CopiedPawn.CrouchHeight;
    CrouchRadius=CopiedPawn.CrouchRadius;
    bUseCylinderCollision = CopiedPawn.bUseCylinderCollision;
    bCrouched=CopiedPawn.bIsCrouched;

    //If we cant use simple collisions, set up the mesh
    if(!bUseCylinderCollision)
    {
        //snarf LinkMesh is causing crashes, works ok without it
		if(M != None && M.bUseLinkMesh)
			LinkMesh(CopiedPawn.Mesh); // This is required for high pingers to be able to hit vehicles properly; cylinders don't work - Calypto

		// for weapon pawn, we need the vehicle's collision radius, not the turret
		if(ONSWeaponPawn(CopiedPawn) != None)
		{
			// Check if the VehicleBase actually exists before accessing its properties
			if (ONSWeaponPawn(CopiedPawn).VehicleBase != None)
			{
				SetCollisionSize(ONSWeaponPawn(CopiedPawn).VehicleBase.CollisionRadius, ONSWeaponPawn(CopiedPawn).VehicleBase.CollisionHeight);
			}
			else
			{
				// Fallback to the turret's own collision if VehicleBase is missing
				SetCollisionSize(CopiedPawn.CollisionRadius, CopiedPawn.CollisionHeight);
			}
		}
    }
    else
    {
        SetCollisionSize(CopiedPawn.CollisionRadius, CopiedPawn.CollisionHeight);
    }

    // NATIVE-COPY-TRACE: with no mesh, the copy's primitive is the engine's plain
    // cylinder. A copy that once had a vehicle's mesh linked keeps the old path.
    bNativeTrace = bUseCylinderCollision && Mesh == None;

    // MESH-CULL
    if(bUseCylinderCollision)
        MeshReach = 0.0;
    else
        SetMeshReach();
}

// MESH-CULL: the distance from this copy's origin that holds all of its collision at
// any rotation. The mesh's bounding sphere (scaled by DrawScale) plus how far its
// centre sits from the origin covers every rotation. Collision (a collision static mesh
// or bone boxes) normally lies inside the visible mesh; the 1.5x margin and 64 uu cover
// collision that reaches a little beyond it. Never less than the cylinder's reach, for
// a copy with no mesh.
function SetMeshReach()
{
    local plane S;
    local vector Offset;
    local EDrawType OldDrawType;

    // Only a DT_Mesh actor's sphere includes the mesh's own scale and origin
    // (MeshToWorld), which its collision uses. The copy is hidden; restore it after.
    if(Mesh != None && DrawType != DT_Mesh)
    {
        OldDrawType = DrawType;
        SetDrawType(DT_Mesh);
        S = GetRenderBoundingSphere();
        SetDrawType(OldDrawType);
    }
    else
        S = GetRenderBoundingSphere();
    Offset.X = S.X - Location.X;
    Offset.Y = S.Y - Location.Y;
    Offset.Z = S.Z - Location.Z;
    MeshReach = FMax(1.5 * (S.W + VSize(Offset)) + 64.0, CollisionRadius + CollisionHeight + 1.0);
}

/*
What happens if its not an xpawn and its changing shapes?
*/
function GoToPawn()
{
    if(CopiedPawn == none)
        return;

    PendingLocation = CopiedPawn.Location;
    // A cylinder is the same at any rotation; a mesh copy (vehicles) has to face
    // the way the pawn does
    bPendingRotation = !bUseCylinderCollision;
    if(bPendingRotation)
        PendingRotation = CopiedPawn.Rotation;
    SetCollisionSize(CopiedPawn.CollisionRadius,CopiedPawn.CollisionHeight);

    if(bUseCylinderCollision)
    {
        if(!bCrouched && CopiedPawn.bIsCrouched)
        {
             SetCollisionSize(CrouchRadius, CrouchHeight);
             bCrouched=True;
        }
        else if(bCrouched && !CopiedPawn.bIsCrouched)
        {
            SetCollisionSize(default.CollisionRadius, default.CollisionHeight);
            bCrouched=false;
        }
    }

    bPendingPlace = true;
}

/*
What happens if its not an xpawn and its changing shapes?
*/
function TimeTravelPawn(float dt)
{
    local int Floor, Ceiling, Lo, Hi, Pivot;
    local bool bCeiling;
  //  local vector V;
    local vector V2;
    local float StampDT;
    local float Alpha;
  //  local float Interpdt;

    bPendingPlace = false;
    if(CopiedPawn == none || CopiedPawn.DrivenVehicle!=None)
       return;
    StampDT = M.ClientTimeStamp - dt;
    //Usually already off; turning off an actor that is already off does nothing
    if(bCollideActors)
        SetCollision(false);

    //We cant backtrack, too recent, just go straight to the pawn
    if(PawnHistory.Length == HistoryStart || PawnHistory[PawnHistory.Length-1].TimeStamp < StampDT )
    {
        GoToPawn();
        return;
    }

    //Sandwich between 2 history parts Ceiling and Floor
    //History is in TimeStamp order, so binary search for Floor (the oldest
    //live entry at or after StampDT). Ceiling is the entry just before it.
    Lo = HistoryStart;
    Hi = PawnHistory.Length-1;
    while(Lo < Hi)
    {
        Pivot = (Lo + Hi) / 2;
        if(PawnHistory[Pivot].TimeStamp >= StampDT)
            Hi = Pivot;
        else
            Lo = Pivot + 1;
    }
    Floor = Lo;
    if(Floor > HistoryStart)
    {
        bCeiling=true;
        Ceiling = Floor - 1;
    }

    if(bCeiling)
    {
        /* if(bFloor)
         {
             // interpolate between the 2 locations based on stampDT
             Alpha = (PawnHistory[Floor].TimeStamp - StampDT) / (PawnHistory[Floor].TimeStamp - PawnHistory[ceiling].TimeStamp);
             if(Alpha > 1.0 || alpha < 0.0)
                log("Error, alpha out of expected range");

             V.X = lerp(Alpha, PawnHistory[Floor].Location.X, PawnHistory[ceiling].Location.X, true);
             V.Y = lerp(Alpha, PawnHistory[Floor].Location.Y, PawnHistory[ceiling].Location.Y, true);
             V.Z = lerp(Alpha, PawnHistory[Floor].Location.Z, PawnHistory[ceiling].Location.Z, true);
         }
         else
         {
            log("Error, no floor");
         }
        */
         /* Highest gravity error at center of the 2 samples, 0 at ends
         This doesn't amount to a pinch of shit on any realistic tickrate
         but might as well keep it for now, can always remove it later*/
       /*  if(PawnHistory[Floor].Physics == PHYS_FALLING && PawnHistory[Ceiling].Physics == PHYS_FALLING)
         {
             if(alpha > 0.50)
                InterpDT= (1.0-Alpha)*(PawnHistory[Floor].TimeStamp - PawnHistory[ceiling].TimeStamp);
             else
                InterpDT = (Alpha)*(PawnHistory[Floor].TimeStamp - PawnHistory[ceiling].TimeStamp);
             V = V - 0.5*CopiedPawn.PhysicsVolume.Gravity*Square(InterpDT);   //close enough??
         }     */


         // Linear blend between the 2 samples, same as InterpCurveEval did
         // (StampDT is strictly after Ceiling, so the divisor is never 0)
         Alpha = (StampDT - PawnHistory[Ceiling].TimeStamp) / (PawnHistory[Floor].TimeStamp - PawnHistory[Ceiling].TimeStamp);
         V2 = PawnHistory[Ceiling].Location + (PawnHistory[Floor].Location - PawnHistory[Ceiling].Location) * Alpha;

         PendingLocation = V2;

         if(bUseCylinderCollision)
         {
             if(!bCrouched && PawnHistory[Floor].bCrouched && PawnHistory[Ceiling].bCrouched)
             {
                 SetCollisionSize(CrouchRadius, CrouchHeight);
                 bCrouched=True;
             }
             else if(bCrouched && (!PawnHistory[Floor].bCrouched || !PawnHistory[Ceiling].bCrouched))
             {
                 SetCollisionSize(default.CollisionRadius, default.CollisionHeight);
                 bCrouched=false;
             }
         }

         /* Maybe interpolate rotation? */


    }
    else
    {
          /* FixMe:  This shouldn't need to be set unless it changes, but for now
         lets just be safe and set it every time for now*/
         if(PawnHistory[Floor].bCrouched)
             SetCollisionSize(CrouchRadius, CrouchHeight);
         else if(xPawn(CopiedPawn) != None)
             SetCollisionSize(default.CollisionRadius, default.CollisionHeight);
         else if(bUseCylinderCollision)
             SetCollisionSize(CopiedPawn.CollisionRadius, CopiedPawn.CollisionHeight);

         PendingLocation = PawnHistory[Floor].Location;
    }
    PendingRotation = PawnHistory[Floor].Rotation;
    bPendingRotation = true;

	// Add checks for vehicles to not use cylinders (and use LinkMesh instead), otherwise it causes hitscan noregs on high ping (>70ms)..
	// Without LinkMesh enabled, this logic will not let you hit the vehicle if the main seat is occupied (if gunner then works fine) - Calypto
    if (CopiedPawn != None)
    {
        // If the copied pawn is a vehicle, and it is attached to another vehicle, it's a passenger seat
        if (Vehicle(CopiedPawn) != None && Vehicle(CopiedPawn.Base) != None)
        {
            // Do not enable collision for passenger seats to prevent the phantom cylinder shield
        }
        else if (CopiedPawn.bCollideActors)
        {
            // Enable collision for infantry and main vehicles
            bPendingPlace = true;
        }
    }
}

// Called by MutUTComp.TimeTravelTrace before each trace. Moving a copy and turning
// its collision on are the expensive part of time travel (zone lookups, overlap
// checks, touch events), so only copies the trace line can reach are placed. The
// rest stay pending for any later trace in the same shot.
function PlaceNear(vector Start, vector Dir, float DirSizeSq)
{
    local vector P;
    local float T, Reach;

    // Lag-compensated traces are lines, which can only touch a cylinder if they
    // pass within its bounding sphere. A mesh copy uses a bound worked out from its
    // mesh (MESH-CULL, see SetMeshReach).
    if(bUseCylinderCollision)
        Reach = CollisionRadius + CollisionHeight + 1.0;
    else
        Reach = MeshReach; // MESH-CULL
    if(Reach > 0.0)
    {
        // P = offset from the closest point on the trace to the copy
        P = PendingLocation - Start;
        T = P dot Dir;
        if(T > 0.0)
        {
            if(T >= DirSizeSq)
                P -= Dir;
            else
                P -= Dir * (T / DirSizeSq);
        }
        if((P dot P) > Reach * Reach)
            return;
    }

    Place();
}

// NATIVE-COPY-TRACE: whether the line Start-End hits this copy where TimeTravelPawn
// rewound it (PendingLocation), without moving it. TraceThisActor tests the actor's
// own primitive, with no collision hash and no need for bCollideActors (engine
// UnScript.cpp execTraceThisActor), using the same cylinder test as TraceActors. A
// cylinder is the same wherever it is, so the line is shifted by the difference
// instead of moving the copy, and the hit shifted back. Only for bNativeTrace copies.
final function bool NativeTrace(out vector HitLoc, out vector HitNorm, vector Start, vector End)
{
    local vector Off;

    Off = Location - PendingLocation;
    if(TraceThisActor(HitLoc, HitNorm, End + Off, Start + Off)) // true = no hit
        return false;
    HitLoc -= Off;
    return true;
}

// Moves the copy to where TimeTravelPawn rewound it and turns its collision on
function Place()
{
    bPendingPlace = false;
    SetLocation(PendingLocation);
    if(bPendingRotation)
        SetRotation(PendingRotation);
    SetCollision(true);
}

function TurnOffCollision()
{
    bPendingPlace = false;
    //Called on every copy after every shot, most of which were never turned on
    if(bCollideActors)
        SetCollision(false);
}

function AddPawnToList(Pawn Other)
{
    // Already got it, dont bother.
    // snarf this was commented out, uncommenting since it might be needed?
    // if(Other == CopiedPawn)
    //    return;         

    if(next==None)
    {
        Next = Spawn(class'PawnCollisionCopy');
        Next.SetPawn(Other);
    }
    else
       Next.AddPawnToList(Other);
}

//snarf
function PawnCollisionCopy RemovePawnFromList(Pawn Other, PawnCollisionCopy Head)
{
    local PawnCollisionCopy Current, Previous;
    Current = Head;
    while(Current != None)
    {
        if(Current.CopiedPawn == Other)
        {
            if(Previous == None)
            {
                Head = Current.Next;
            }
            else
            {
                Previous.Next = Current.Next;
            }
            Current.CopiedPawn=None;
            Current.LinkMesh(None);
            Current.Destroy();
            return Head;
        }

        Previous = Current;
        Current = Current.Next;
    }

    return Head;
}

//Remove old pawns, returns what Next should be for the caller
//PawnCollisionCopies
function PawnCollisionCopy RemoveOldPawns()
{
    if(CopiedPawn == none)
    {
        bNormalDestroy=True;
        Destroy();
        if(Next!=None)
            return Next.RemoveOldPawns();
        return none;
    }
    else if(Next!=None)
        Next = Next.RemoveOldPawns();
    return self;
}

/* damage the copied pawn, NOT THIS */
event TakeDamage(int Damage, Pawn EventInstigator, vector HitLocation, vector Momentum, class<DamageType> DamageType)
{
    Warn("Pawn collision copy should never take damage");
}

event destroyed()
{
//	if(!bNormalDestroy)
//		Warn("DESTROYED WITHOUT SETTING UP LIST");

	LinkMesh(None);
	super.Destroyed();
}

function Identify()
{
   if(CopiedPawn==None)
      Log("PCC: No pawn");
   else
   {
      if(CopiedPawn.PlayerReplicationInfo!=None)
          Log("PCC: Pawn"@CopiedPawn.PlayerReplicationInfo.PlayerName);
      else
          Log("PCC: Unnamed Pawn");
   }
}

function tick(float DeltaTime)
{
    local int i;
    local float Now;

    if(CopiedPawn==None)
        return;

    Now = M.ClientTimeStamp;

    //Add the pawn's current state to the history
    i=Pawnhistory.Length;
    PawnHistory.Length=i+1;
    PawnHistory[i].Location = CopiedPawn.Location;
    PawnHistory[i].Rotation = CopiedPawn.Rotation;
    PawnHistory[i].bCrouched = CopiedPawn.bIsCrouched;
    PawnHistory[i].TimeStamp = Now;
    //PawnHistory[i].Physics = CopiedPawn.Physics;

    //Drop history older than MAX_HISTORY_LENGTH
    while(HistoryStart < PawnHistory.Length && PawnHistory[HistoryStart].TimeStamp + MAX_HISTORY_LENGTH < Now)
        HistoryStart++;
    if(HistoryStart >= HISTORY_REMOVE_BATCH)
    {
        PawnHistory.Remove(0, HistoryStart);
        HistoryStart = 0;
    }
}

defaultproperties
{
    RemoteRole=ROLE_NONE
    Physics=PHYS_NONE

    //Dont collide with ANYTHING but the traces if we can avoid it
    bCollideActors=false
    bCollideWorld=false
    bBlockActors=false
    bBlockPlayers=false
    bProjTarget=false
    bBlockProjectiles=false
    bDisturbFluidSurface=false
    bCanBeDamaged=false
    bAcceptsProjectors=false
    bCanTeleport=false
    bHidden=true
    bOnlyDirtyReplication=true
	bSkipActorPropertyReplication=true

    CollisionRadius=25.000000    //Direct copies from xPawn
    CollisionHeight=44.000000

    CrouchHeight=29.000000   //Direct copies from xPawn
    CrouchRadius=25.000000
    MAX_HISTORY_LENGTH=0.35
}

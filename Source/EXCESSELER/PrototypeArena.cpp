#include "PrototypeArena.h"

#include "Components/SceneComponent.h"
#include "Components/StaticMeshComponent.h"
#include "Engine/StaticMesh.h"
#include "UObject/ConstructorHelpers.h"

APrototypeArena::APrototypeArena()
{
    ArenaRoot = CreateDefaultSubobject<USceneComponent>(TEXT("ArenaRoot"));
    SetRootComponent(ArenaRoot);
    ArenaRoot->SetMobility(EComponentMobility::Static);

    static ConstructorHelpers::FObjectFinder<UStaticMesh> Cube(TEXT("/Engine/BasicShapes/Cube.Cube"));
    if (!Cube.Succeeded())
    {
        return;
    }

    // The engine cube is 100 cm across; the floor surface is at Z = 0.
    AddBox(TEXT("Floor"), Cube.Object, FVector(0, 0, -50), FVector(40, 40, 1));
    AddBox(TEXT("NorthWall"), Cube.Object, FVector(0, 2000, 200), FVector(40, 1, 4));
    AddBox(TEXT("SouthWall"), Cube.Object, FVector(0, -2000, 200), FVector(40, 1, 4));
    AddBox(TEXT("EastWall"), Cube.Object, FVector(2000, 0, 200), FVector(1, 40, 4));
    AddBox(TEXT("WestWall"), Cube.Object, FVector(-2000, 0, 200), FVector(1, 40, 4));

    AddBox(TEXT("StepOne"), Cube.Object, FVector(-250, 0, 20), FVector(3, 3, 0.4));
    AddBox(TEXT("StepTwo"), Cube.Object, FVector(100, 0, 45), FVector(3, 3, 0.9));
    AddBox(TEXT("StepThree"), Cube.Object, FVector(450, 0, 80), FVector(3, 3, 1.6));
    AddBox(TEXT("HighPlatform"), Cube.Object, FVector(900, 0, 120), FVector(5, 5, 2.4));

    AddBox(TEXT("ObstacleOne"), Cube.Object, FVector(-400, 700, 100), FVector(2, 2, 2));
    AddBox(TEXT("ObstacleTwo"), Cube.Object, FVector(200, 900, 150), FVector(4, 1, 3));
    AddBox(TEXT("ObstacleThree"), Cube.Object, FVector(800, -800, 75), FVector(1, 5, 1.5));
    AddBox(TEXT("PushableBlock"), Cube.Object, FVector(-900, 150, 50), FVector(1, 1, 1), true);
}

void APrototypeArena::AddBox(const TCHAR* Name, UStaticMesh* Mesh, const FVector& Location, const FVector& Scale, bool bSimulatePhysics)
{
    UStaticMeshComponent* Box = CreateDefaultSubobject<UStaticMeshComponent>(FName(Name));
    Box->SetupAttachment(ArenaRoot);
    Box->SetStaticMesh(Mesh);
    Box->SetRelativeLocation(Location);
    Box->SetRelativeScale3D(Scale);
    Box->SetMobility(bSimulatePhysics ? EComponentMobility::Movable : EComponentMobility::Static);
    Box->SetCollisionProfileName(bSimulatePhysics ? TEXT("PhysicsActor") : TEXT("BlockAll"));
    Box->SetCollisionResponseToChannel(ECC_Visibility, ECR_Block);
    Box->SetSimulatePhysics(bSimulatePhysics);
}

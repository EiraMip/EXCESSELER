#pragma once

#include "CoreMinimal.h"
#include "GameFramework/Actor.h"
#include "PrototypeArena.generated.h"

class USceneComponent;
class UStaticMesh;

UCLASS()
class EXCESSELER_API APrototypeArena : public AActor
{
    GENERATED_BODY()

public:
    APrototypeArena();

private:
    UPROPERTY()
    TObjectPtr<USceneComponent> ArenaRoot;

    void AddBox(const TCHAR* Name, UStaticMesh* Mesh, const FVector& Location, const FVector& Scale, bool bSimulatePhysics = false);
};

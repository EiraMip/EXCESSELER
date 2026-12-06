#include "PrototypeGameMode.h"

#include "PrototypeArena.h"
#include "PrototypeCharacter.h"
#include "PrototypeHUD.h"
#include "Components/LightComponent.h"
#include "Components/SkyLightComponent.h"
#include "Engine/DirectionalLight.h"
#include "Engine/SkyLight.h"
#include "Engine/World.h"
#include "GameFramework/PlayerStart.h"

APrototypeGameMode::APrototypeGameMode()
{
    DefaultPawnClass = APrototypeCharacter::StaticClass();
    HUDClass = APrototypeHUD::StaticClass();
}

void APrototypeGameMode::InitGame(const FString& MapName, const FString& Options, FString& ErrorMessage)
{
    Super::InitGame(MapName, Options, ErrorMessage);

    UWorld* World = GetWorld();
    FActorSpawnParameters SpawnParameters;
    SpawnParameters.SpawnCollisionHandlingOverride = ESpawnActorCollisionHandlingMethod::AlwaysSpawn;
    World->SpawnActor<APrototypeArena>(FVector::ZeroVector, FRotator::ZeroRotator, SpawnParameters);
    World->SpawnActor<APlayerStart>(FVector(-1400.0f, 0.0f, 100.0f), FRotator::ZeroRotator, SpawnParameters);
    if (ADirectionalLight* Sun = World->SpawnActor<ADirectionalLight>(FVector::ZeroVector, FRotator(-50.0f, -30.0f, 0.0f), SpawnParameters))
    {
        Sun->GetLightComponent()->SetMobility(EComponentMobility::Movable);
        Sun->GetLightComponent()->SetIntensity(10.0f);
    }
    if (ASkyLight* Sky = World->SpawnActor<ASkyLight>(FVector::ZeroVector, FRotator::ZeroRotator, SpawnParameters))
    {
        Sky->GetLightComponent()->SetMobility(EComponentMobility::Movable);
    }
}

#include "PrototypeCharacter.h"

#include "Camera/CameraComponent.h"
#include "Components/CapsuleComponent.h"
#include "Components/InputComponent.h"
#include "Components/PrimitiveComponent.h"
#include "Engine/World.h"
#include "GameFramework/CharacterMovementComponent.h"

APrototypeCharacter::APrototypeCharacter()
{
    GetCapsuleComponent()->InitCapsuleSize(42.0f, 96.0f);
    FirstPersonCamera = CreateDefaultSubobject<UCameraComponent>(TEXT("FirstPersonCamera"));
    FirstPersonCamera->SetupAttachment(GetCapsuleComponent());
    FirstPersonCamera->SetRelativeLocation(FVector(0.0f, 0.0f, 64.0f));
    FirstPersonCamera->bUsePawnControlRotation = true;

    bUseControllerRotationYaw = true;
    GetCharacterMovement()->bOrientRotationToMovement = false;
    GetCharacterMovement()->MaxWalkSpeed = WalkSpeed;
    GetCharacterMovement()->JumpZVelocity = 600.0f;
    GetCharacterMovement()->AirControl = 0.35f;
}

void APrototypeCharacter::BeginPlay()
{
    Super::BeginPlay();
    // Blueprint defaults are applied after the native constructor.
    GetCharacterMovement()->MaxWalkSpeed = WalkSpeed;
}

void APrototypeCharacter::SetupPlayerInputComponent(UInputComponent* PlayerInputComponent)
{
    Super::SetupPlayerInputComponent(PlayerInputComponent);
    check(PlayerInputComponent);
    PlayerInputComponent->BindAxis("MoveForward", this, &APrototypeCharacter::MoveForward);
    PlayerInputComponent->BindAxis("MoveRight", this, &APrototypeCharacter::MoveRight);
    PlayerInputComponent->BindAxis("Turn", this, &APawn::AddControllerYawInput);
    PlayerInputComponent->BindAxis("LookUp", this, &APawn::AddControllerPitchInput);
    PlayerInputComponent->BindAction("Jump", IE_Pressed, this, &ACharacter::Jump);
    PlayerInputComponent->BindAction("Jump", IE_Released, this, &ACharacter::StopJumping);
    PlayerInputComponent->BindAction("Run", IE_Pressed, this, &APrototypeCharacter::StartRunning);
    PlayerInputComponent->BindAction("Run", IE_Released, this, &APrototypeCharacter::StopRunning);
    PlayerInputComponent->BindAction("Interact", IE_Pressed, this, &APrototypeCharacter::Interact);
}

void APrototypeCharacter::MoveForward(float Value)
{
    AddMovementInput(GetActorForwardVector(), Value);
}

void APrototypeCharacter::MoveRight(float Value)
{
    AddMovementInput(GetActorRightVector(), Value);
}

void APrototypeCharacter::StartRunning()
{
    GetCharacterMovement()->MaxWalkSpeed = RunSpeed;
}

void APrototypeCharacter::StopRunning()
{
    GetCharacterMovement()->MaxWalkSpeed = WalkSpeed;
}

void APrototypeCharacter::Interact()
{
    const FVector Start = FirstPersonCamera->GetComponentLocation();
    const FVector Direction = FirstPersonCamera->GetForwardVector();
    FHitResult Hit;
    FCollisionQueryParams Params(SCENE_QUERY_STAT(PrototypeInteraction), false, this);
    if (GetWorld()->LineTraceSingleByChannel(Hit, Start, Start + Direction * InteractionDistance, ECC_Visibility, Params))
    {
        UPrimitiveComponent* HitComponent = Hit.GetComponent();
        if (HitComponent && HitComponent->IsSimulatingPhysics())
        {
            HitComponent->AddImpulse(Direction * PushSpeed, NAME_None, true);
        }
    }
}

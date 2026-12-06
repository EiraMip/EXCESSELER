#include "PrototypeHUD.h"

#include "Engine/Canvas.h"

void APrototypeHUD::DrawHUD()
{
    Super::DrawHUD();
    if (!Canvas)
    {
        return;
    }

    const float X = Canvas->ClipX * 0.5f;
    const float Y = Canvas->ClipY * 0.5f;
    DrawLine(X - 5.0f, Y, X + 5.0f, Y, FLinearColor::White, 1.0f);
    DrawLine(X, Y - 5.0f, X, Y + 5.0f, FLinearColor::White, 1.0f);
}

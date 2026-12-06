using UnrealBuildTool;
using System.Collections.Generic;

public class EXCESSELEREditorTarget : TargetRules
{
    public EXCESSELEREditorTarget(TargetInfo Target) : base(Target)
    {
        Type = TargetType.Editor;
        DefaultBuildSettings = BuildSettingsVersion.V4;
        IncludeOrderVersion = EngineIncludeOrderVersion.Unreal5_4;
        ExtraModuleNames.Add("EXCESSELER");
    }
}

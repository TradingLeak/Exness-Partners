#!/usr/bin/env python3
"""Generates ExnessPartners.xcodeproj/project.pbxproj from the source tree.

Run from the repository root:
    python3 tools/generate_project.py

The generated project has zero external dependencies (pure SwiftUI),
so it builds with a plain Xcode install or on GitHub Actions macOS runners.
"""

import hashlib
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC_DIR = os.path.join(ROOT, "ExnessPartners", "ExnessPartners")
PROJECT_DIR = os.path.join(ROOT, "ExnessPartners.xcodeproj")

TARGET_NAME = "ExnessPartners"
PRODUCT_NAME = "ExnessPartners"
BUNDLE_ID = "com.tradingleak.exnesspartners"


def uid(kind: str, path: str) -> str:
    digest = hashlib.md5(f"{kind}:{path}".encode()).hexdigest().upper()
    return digest[:24]


def collect_swift_files():
    files = []
    for dirpath, _dirnames, filenames in os.walk(SRC_DIR):
        for name in sorted(filenames):
            if name.endswith(".swift"):
                full = os.path.join(dirpath, name)
                rel = os.path.relpath(full, SRC_DIR)
                files.append(rel)
    return sorted(files)


def main():
    swift_files = collect_swift_files()
    if not swift_files:
        print("No Swift files found under", SRC_DIR, file=sys.stderr)
        sys.exit(1)

    # --- IDs ---------------------------------------------------------------
    project_id = uid("project", "ExnessPartners.xcodeproj")
    main_group_id = uid("group", "main")
    products_group_id = uid("group", "products")
    src_outer_group_id = uid("group", "ExnessPartners-outer")
    src_group_id = uid("group", "ExnessPartners")
    app_group_id = uid("group", "App")
    core_group_id = uid("group", "Core")
    views_group_id = uid("group", "Views")
    target_id = uid("target", TARGET_NAME)
    product_ref_id = uid("fileref", "product")
    sources_phase_id = uid("phase", "sources")
    frameworks_phase_id = uid("phase", "frameworks")
    resources_phase_id = uid("phase", "resources")
    project_config_list_id = uid("configlist", "project")
    target_config_list_id = uid("configlist", "target")
    project_debug_id = uid("config", "project-debug")
    project_release_id = uid("config", "project-release")
    target_debug_id = uid("config", "target-debug")
    target_release_id = uid("config", "target-release")

    assets_ref_id = uid("fileref", "Assets.xcassets")
    info_ref_id = uid("fileref", "Info.plist")
    assets_build_id = uid("buildfile", "Assets.xcassets")

    swift_refs = {}
    swift_builds = {}
    for rel in swift_files:
        swift_refs[rel] = uid("fileref", rel)
        swift_builds[rel] = uid("buildfile", rel)

    # --- Grouping by folder -------------------------------------------------
    folders = {}
    for rel in swift_files:
        folder = os.path.dirname(rel) or "."
        folders.setdefault(folder, []).append(rel)

    def group_id_for(folder: str) -> str:
        return {
            "App": app_group_id,
            "Core": core_group_id,
            "Views": views_group_id,
        }.get(folder, src_group_id)

    # --- Build file section -------------------------------------------------
    build_files = []
    for rel in swift_files:
        build_files.append(
            f"\t\t{swift_builds[rel]} /* {os.path.basename(rel)} in Sources */ = "
            f"{{isa = PBXBuildFile; fileRef = {swift_refs[rel]} /* {os.path.basename(rel)} */; }};"
        )
    build_files.append(
        f"\t\t{assets_build_id} /* Assets.xcassets in Resources */ = "
        f"{{isa = PBXBuildFile; fileRef = {assets_ref_id} /* Assets.xcassets */; }};"
    )

    # --- File reference section ---------------------------------------------
    file_refs = []
    for rel in swift_files:
        file_refs.append(
            f"\t\t{swift_refs[rel]} /* {os.path.basename(rel)} */ = "
            f"{{isa = PBXFileReference; lastKnownFileType = sourcecode.swift; "
            f"path = {os.path.basename(rel)}; sourceTree = \"<group>\"; }};"
        )
    file_refs.append(
        f"\t\t{assets_ref_id} /* Assets.xcassets */ = "
        f"{{isa = PBXFileReference; lastKnownFileType = folder.assetcatalog; "
        f"path = Assets.xcassets; sourceTree = \"<group>\"; }};"
    )
    file_refs.append(
        f"\t\t{info_ref_id} /* Info.plist */ = "
        f"{{isa = PBXFileReference; lastKnownFileType = text.plist.xml; "
        f"path = Info.plist; sourceTree = \"<group>\"; }};"
    )
    file_refs.append(
        f"\t\t{product_ref_id} /* {PRODUCT_NAME}.app */ = "
        f"{{isa = PBXFileReference; explicitFileType = wrapper.application; "
        f"includeInIndex = 0; path = {PRODUCT_NAME}.app; sourceTree = BUILT_PRODUCTS_DIR; }};"
    )

    # --- Group section --------------------------------------------------------
    def folder_group(folder: str) -> str:
        children = ",\n".join(
            f"\t\t\t\t{swift_refs[rel]} /* {os.path.basename(rel)} */"
            for rel in folders.get(folder, [])
        )
        return (
            f"\t\t{group_id_for(folder)} /* {folder} */ = {{\n"
            f"\t\t\tisa = PBXGroup;\n"
            f"\t\t\tchildren = (\n{children},\n\t\t\t);\n"
            f"\t\t\tpath = {folder};\n"
            f"\t\t\tsourceTree = \"<group>\";\n"
            f"\t\t}};"
        )

    groups = []
    groups.append(
        f"\t\t{main_group_id} = {{\n"
        f"\t\t\tisa = PBXGroup;\n"
        f"\t\t\tchildren = (\n"
        f"\t\t\t\t{src_outer_group_id} /* ExnessPartners */,\n"
        f"\t\t\t\t{products_group_id} /* Products */,\n"
        f"\t\t\t);\n"
        f"\t\t\tsourceTree = \"<group>\";\n"
        f"\t\t}};"
    )
    groups.append(
        f"\t\t{src_outer_group_id} /* ExnessPartners */ = {{\n"
        f"\t\t\tisa = PBXGroup;\n"
        f"\t\t\tchildren = (\n"
        f"\t\t\t\t{src_group_id} /* ExnessPartners */,\n"
        f"\t\t\t);\n"
        f"\t\t\tpath = ExnessPartners;\n"
        f"\t\t\tsourceTree = \"<group>\";\n"
        f"\t\t}};"
    )
    groups.append(
        f"\t\t{src_group_id} /* ExnessPartners */ = {{\n"
        f"\t\t\tisa = PBXGroup;\n"
        f"\t\t\tchildren = (\n"
        + "".join(
            f"\t\t\t\t{group_id_for(f)} /* {f} */,\n"
            for f in sorted(folders.keys())
        )
        + f"\t\t\t\t{assets_ref_id} /* Assets.xcassets */,\n"
        f"\t\t\t\t{info_ref_id} /* Info.plist */,\n"
        f"\t\t\t);\n"
        f"\t\t\tpath = ExnessPartners;\n"
        f"\t\t\tsourceTree = \"<group>\";\n"
        f"\t\t}};"
    )
    for folder in sorted(folders.keys()):
        groups.append(folder_group(folder))
    groups.append(
        f"\t\t{products_group_id} /* Products */ = {{\n"
        f"\t\t\tisa = PBXGroup;\n"
        f"\t\t\tchildren = (\n"
        f"\t\t\t\t{product_ref_id} /* {PRODUCT_NAME}.app */,\n"
        f"\t\t\t);\n"
        f"\t\t\tname = Products;\n"
        f"\t\t\tsourceTree = \"<group>\";\n"
        f"\t\t}};"
    )

    # --- Build phases ---------------------------------------------------------
    sources_children = ",\n".join(
        f"\t\t\t\t{swift_builds[rel]} /* {os.path.basename(rel)} in Sources */"
        for rel in swift_files
    )
    phases = [
        (
            f"\t\t{sources_phase_id} /* Sources */ = {{\n"
            f"\t\t\tisa = PBXSourcesBuildPhase;\n"
            f"\t\t\tbuildActionMask = 2147483647;\n"
            f"\t\t\tfiles = (\n{sources_children},\n\t\t\t);\n"
            f"\t\t\trunOnlyForDeploymentPostprocessing = 0;\n"
            f"\t\t}};"
        ),
        (
            f"\t\t{frameworks_phase_id} /* Frameworks */ = {{\n"
            f"\t\t\tisa = PBXFrameworksBuildPhase;\n"
            f"\t\t\tbuildActionMask = 2147483647;\n"
            f"\t\t\tfiles = (\n\t\t\t);\n"
            f"\t\t\trunOnlyForDeploymentPostprocessing = 0;\n"
            f"\t\t}};"
        ),
        (
            f"\t\t{resources_phase_id} /* Resources */ = {{\n"
            f"\t\t\tisa = PBXResourcesBuildPhase;\n"
            f"\t\t\tbuildActionMask = 2147483647;\n"
            f"\t\t\tfiles = (\n"
            f"\t\t\t\t{assets_build_id} /* Assets.xcassets in Resources */,\n"
            f"\t\t\t);\n"
            f"\t\t\trunOnlyForDeploymentPostprocessing = 0;\n"
            f"\t\t}};"
        ),
    ]

    # --- Target ---------------------------------------------------------------
    targets = [
        (
            f"\t\t{target_id} /* {TARGET_NAME} */ = {{\n"
            f"\t\t\tisa = PBXNativeTarget;\n"
            f"\t\t\tbuildConfigurationList = {target_config_list_id} /* Build configuration list for PBXNativeTarget \"{TARGET_NAME}\" */;\n"
            f"\t\t\tbuildPhases = (\n"
            f"\t\t\t\t{sources_phase_id} /* Sources */,\n"
            f"\t\t\t\t{frameworks_phase_id} /* Frameworks */,\n"
            f"\t\t\t\t{resources_phase_id} /* Resources */,\n"
            f"\t\t\t);\n"
            f"\t\t\tbuildRules = (\n\t\t\t);\n"
            f"\t\t\tdependencies = (\n\t\t\t);\n"
            f"\t\t\tname = {TARGET_NAME};\n"
            f"\t\t\tproductName = {PRODUCT_NAME};\n"
            f"\t\t\tproductReference = {product_ref_id} /* {PRODUCT_NAME}.app */;\n"
            f"\t\t\tproductType = \"com.apple.product-type.application\";\n"
            f"\t\t}};"
        )
    ]

    # --- Project ---------------------------------------------------------------
    projects = [
        (
            f"\t\t{project_id} /* Project object */ = {{\n"
            f"\t\t\tisa = PBXProject;\n"
            f"\t\t\tattributes = {{\n"
            f"\t\t\t\tBuildIndependentTargetsInParallel = 1;\n"
            f"\t\t\t\tLastSwiftUpdateCheck = 1600;\n"
            f"\t\t\t\tLastUpgradeCheck = 1600;\n"
            f"\t\t\t\tTargetAttributes = {{\n"
            f"\t\t\t\t\t{target_id} = {{\n"
            f"\t\t\t\t\t\tCreatedOnToolsVersion = 16.0;\n"
            f"\t\t\t\t\t}};\n"
            f"\t\t\t\t}};\n"
            f"\t\t\t}};\n"
            f"\t\t\tbuildConfigurationList = {project_config_list_id} /* Build configuration list for PBXProject \"ExnessPartners\" */;\n"
            f"\t\t\tcompatibilityVersion = \"Xcode 16.0\";\n"
            f"\t\t\tdevelopmentRegion = en;\n"
            f"\t\t\thasScannedForEncodings = 0;\n"
            f"\t\t\tknownRegions = (\n\t\t\t\ten,\n\t\t\t\tBase,\n\t\t\t);\n"
            f"\t\t\tmainGroup = {main_group_id};\n"
            f"\t\t\tproductRefGroup = {products_group_id} /* Products */;\n"
            f"\t\t\tprojectDirPath = \"\";\n"
            f"\t\t\tprojectRoot = \"\";\n"
            f"\t\t\ttargets = (\n"
            f"\t\t\t\t{target_id} /* {TARGET_NAME} */,\n"
            f"\t\t\t);\n"
            f"\t\t}};"
        )
    ]

    # --- Build configurations ---------------------------------------------------
    project_common = """
				ALWAYS_SEARCH_USER_PATHS = NO;
				CLANG_ANALYZER_NONNULL = YES;
				CLANG_ANALYZER_NUMBER_OBJECT_CONVERSION = YES_AGGRESSIVE;
				CLANG_CXX_LANGUAGE_STANDARD = "gnu++20";
				CLANG_ENABLE_MODULES = YES;
				CLANG_ENABLE_OBJC_ARC = YES;
				CLANG_ENABLE_OBJC_WEAK = YES;
				CLANG_WARN_BLOCK_CAPTURE_AUTORELEASING = YES;
				CLANG_WARN_BOOL_CONVERSION = YES;
				CLANG_WARN_COMMA = YES;
				CLANG_WARN_CONSTANT_CONVERSION = YES;
				CLANG_WARN_DEPRECATED_OBJC_IMPLEMENTATIONS = YES;
				CLANG_WARN_DIRECT_OBJC_ISA_USAGE = YES_ERROR;
				CLANG_WARN_DOCUMENTATION = YES;
				CLANG_WARN_EMPTY_BODY = YES;
				CLANG_WARN_ENUM_CONVERSION = YES;
				CLANG_WARN_INFINITE_RECURSION = YES;
				CLANG_WARN_INT_CONVERSION = YES;
				CLANG_WARN_NON_LITERAL_NULL_CONVERSION = YES;
				CLANG_WARN_OBJC_IMPLICIT_RETAIN_SELF = YES;
				CLANG_WARN_OBJC_LITERAL_CONVERSION = YES;
				CLANG_WARN_OBJC_ROOT_CLASS = YES_ERROR;
				CLANG_WARN_QUOTED_INCLUDE_IN_FRAMEWORK_HEADER = YES;
				CLANG_WARN_RANGE_LOOP_ANALYSIS = YES;
				CLANG_WARN_STRICT_PROTOTYPES = YES;
				CLANG_WARN_SUSPICIOUS_MOVE = YES;
				CLANG_WARN_UNGUARDED_AVAILABILITY = YES_AGGRESSIVE;
				CLANG_WARN_UNREACHABLE_CODE = YES;
				CLANG_WARN__DUPLICATE_METHOD_MATCH = YES;
				COPY_PHASE_STRIP = NO;
				ENABLE_STRICT_OBJC_MSGSEND = YES;
				GCC_C_LANGUAGE_STANDARD = gnu17;
				GCC_DYNAMIC_NO_PIC = NO;
				GCC_NO_COMMON_BLOCKS = YES;
				GCC_WARN_64_TO_32_BIT_CONVERSION = YES;
				GCC_WARN_ABOUT_RETURN_TYPE = YES_ERROR;
				GCC_WARN_UNDECLARED_SELECTOR = YES;
				GCC_WARN_UNINITIALIZED_AUTOS = YES_AGGRESSIVE;
				GCC_WARN_UNUSED_FUNCTION = YES;
				GCC_WARN_UNUSED_VARIABLE = YES;
				IPHONEOS_DEPLOYMENT_TARGET = 15.0;
				LOCALIZATION_PREFERS_STRING_CATALOGS = YES;
				MTL_FAST_MATH = YES;
				SDKROOT = iphoneos;
				SWIFT_EMIT_LOC_STRINGS = NO;
				SWIFT_VERSION = 5.0;
"""

    project_debug = (
        f"\t\t{project_debug_id} /* Debug */ = {{\n"
        f"\t\t\tisa = XCBuildConfiguration;\n"
        f"\t\t\tbuildSettings = {{{project_common}\n"
        f"\t\t\t\tDEBUG_INFORMATION_FORMAT = dwarf;\n"
        f"\t\t\t\tENABLE_TESTABILITY = YES;\n"
        f"\t\t\t\tGCC_OPTIMIZATION_LEVEL = 0;\n"
        f"\t\t\t\tGCC_PREPROCESSOR_DEFINITIONS = (\n"
        f"\t\t\t\t\t\"DEBUG=1\",\n"
        f"\t\t\t\t\t\"$(inherited)\",\n"
        f"\t\t\t\t);\n"
        f"\t\t\t\tMTL_ENABLE_DEBUG_INFO = INCLUDE_SOURCE;\n"
        f"\t\t\t\tONLY_ACTIVE_ARCH = YES;\n"
        f"\t\t\t\tSWIFT_ACTIVE_COMPILATION_CONDITIONS = DEBUG;\n"
        f"\t\t\t\tSWIFT_OPTIMIZATION_LEVEL = \"-Onone\";\n"
        f"\t\t\t}};\n"
        f"\t\t\tname = Debug;\n"
        f"\t\t}};"
    )

    project_release = (
        f"\t\t{project_release_id} /* Release */ = {{\n"
        f"\t\t\tisa = XCBuildConfiguration;\n"
        f"\t\t\tbuildSettings = {{{project_common}\n"
        f"\t\t\t\tDEBUG_INFORMATION_FORMAT = \"dwarf-with-dsym\";\n"
        f"\t\t\t\tENABLE_NS_ASSERTIONS = NO;\n"
        f"\t\t\t\tMTL_ENABLE_DEBUG_INFO = NO;\n"
        f"\t\t\t\tSWIFT_COMPILATION_MODE = wholemodule;\n"
        f"\t\t\t\tSWIFT_OPTIMIZATION_LEVEL = \"-O\";\n"
        f"\t\t\t\tVALIDATE_PRODUCT = YES;\n"
        f"\t\t\t}};\n"
        f"\t\t\tname = Release;\n"
        f"\t\t}};"
    )

    target_common = f"""
				ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon;
				ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME = AccentColor;
				CODE_SIGN_IDENTITY = "-";
				CODE_SIGN_STYLE = Manual;
				CURRENT_PROJECT_VERSION = 1;
				DEVELOPMENT_TEAM = "";
				GENERATE_INFOPLIST_FILE = NO;
				INFOPLIST_FILE = ExnessPartners/ExnessPartners/Info.plist;
				LD_RUNPATH_SEARCH_PATHS = (
					"$(inherited)",
					"@executable_path/Frameworks",
				);
				MARKETING_VERSION = 1.0;
				PRODUCT_BUNDLE_IDENTIFIER = {BUNDLE_ID};
				PRODUCT_NAME = {PRODUCT_NAME};
				SWIFT_VERSION = 5.0;
				TARGETED_DEVICE_FAMILY = "1,2";
"""

    target_debug = (
        f"\t\t{target_debug_id} /* Debug */ = {{\n"
        f"\t\t\tisa = XCBuildConfiguration;\n"
        f"\t\t\tbuildSettings = {{{target_common}\n"
        f"\t\t\t}};\n"
        f"\t\t\tname = Debug;\n"
        f"\t\t}};"
    )

    target_release = (
        f"\t\t{target_release_id} /* Release */ = {{\n"
        f"\t\t\tisa = XCBuildConfiguration;\n"
        f"\t\t\tbuildSettings = {{{target_common}\n"
        f"\t\t\t}};\n"
        f"\t\t\tname = Release;\n"
        f"\t\t}};"
    )

    config_lists = [
        (
            f"\t\t{project_config_list_id} /* Build configuration list for PBXProject \"ExnessPartners\" */ = {{\n"
            f"\t\t\tisa = XCConfigurationList;\n"
            f"\t\t\tbuildConfigurations = (\n"
            f"\t\t\t\t{project_debug_id} /* Debug */,\n"
            f"\t\t\t\t{project_release_id} /* Release */,\n"
            f"\t\t\t);\n"
            f"\t\t\tdefaultConfigurationIsVisible = 0;\n"
            f"\t\t\tdefaultConfigurationName = Release;\n"
            f"\t\t}};"
        ),
        (
            f"\t\t{target_config_list_id} /* Build configuration list for PBXNativeTarget \"{TARGET_NAME}\" */ = {{\n"
            f"\t\t\tisa = XCConfigurationList;\n"
            f"\t\t\tbuildConfigurations = (\n"
            f"\t\t\t\t{target_debug_id} /* Debug */,\n"
            f"\t\t\t\t{target_release_id} /* Release */,\n"
            f"\t\t\t);\n"
            f"\t\t\tdefaultConfigurationIsVisible = 0;\n"
            f"\t\t\tdefaultConfigurationName = Release;\n"
            f"\t\t}};"
        ),
    ]

    sections = [
        ("PBXBuildFile", build_files),
        ("PBXFileReference", file_refs),
        ("PBXFrameworksBuildPhase", [phases[1]]),
        ("PBXGroup", groups),
        ("PBXNativeTarget", targets),
        ("PBXProject", projects),
        ("PBXResourcesBuildPhase", [phases[2]]),
        ("PBXSourcesBuildPhase", [phases[0]]),
        ("XCBuildConfiguration", [project_debug, project_release, target_debug, target_release]),
        ("XCConfigurationList", config_lists),
    ]

    lines = [
        "// !$*UTF8*$!",
        "{",
        "\tarchiveVersion = 1;",
        "\tclasses = {",
        "\t};",
        "\tobjectVersion = 60;",
        "\tobjects = {",
        "",
    ]
    for name, entries in sections:
        lines.append(f"/* Begin {name} section */")
        lines.extend(entries)
        lines.append(f"/* End {name} section */")
        lines.append("")
    lines.append("\t};")
    lines.append("\trootObject = " + project_id + " /* Project object */;")
    lines.append("}")
    lines.append("")

    os.makedirs(PROJECT_DIR, exist_ok=True)
    out_path = os.path.join(PROJECT_DIR, "project.pbxproj")
    with open(out_path, "w") as fh:
        fh.write("\n".join(lines))
    print(f"Wrote {out_path} with {len(swift_files)} Swift files")

    # --- Shared scheme ---------------------------------------------------------
    scheme_dir = os.path.join(PROJECT_DIR, "xcshareddata", "xcschemes")
    os.makedirs(scheme_dir, exist_ok=True)
    ref = (
        f'<BuildableReference BuildableIdentifier="primary" '
        f'BlueprintIdentifier="{target_id}" BuildableName="{PRODUCT_NAME}.app" '
        f'BlueprintName="{TARGET_NAME}" ReferencedContainer="container:ExnessPartners.xcodeproj"/>'
    )
    scheme = f"""<?xml version="1.0" encoding="UTF-8"?>
<Scheme LastUpgradeVersion="1600" version="1.7">
   <BuildAction parallelizeBuildables="YES" buildImplicitDependencies="YES" runPostActionsOnFailure="NO">
      <BuildActionEntries>
         <BuildActionEntry buildForTesting="YES" buildForRunning="YES" buildForProfiling="YES" buildForArchiving="YES" buildForAnalyzing="YES">
            {ref}
         </BuildActionEntry>
      </BuildActionEntries>
   </BuildAction>
   <TestAction buildConfiguration="Debug" selectedDebuggerIdentifier="Xcode.DebuggerFoundation.Debugger.LLDB" selectedLauncherIdentifier="Xcode.DebuggerFoundation.Launcher.LLDB" shouldUseLaunchSchemeArgsEnv="YES" onlyGenerateCoverageForSpecifiedTargets="NO">
      <MacroExpansion>
         {ref}
      </MacroExpansion>
      <Testables>
      </Testables>
   </TestAction>
   <LaunchAction buildConfiguration="Debug" selectedDebuggerIdentifier="Xcode.DebuggerFoundation.Debugger.LLDB" selectedLauncherIdentifier="Xcode.DebuggerFoundation.Launcher.LLDB" launchStyle="0" useCustomWorkingDirectory="NO" ignoresPersistentStateOnLaunch="NO" debugDocumentVersioning="YES" debugServiceExtension="internal" enableGPUValidationMode="1" allowLocationSimulation="YES">
      <BuildableProductRunnable runnableDebuggingMode="0">
         {ref}
      </BuildableProductRunnable>
   </LaunchAction>
   <ProfileAction buildConfiguration="Release" shouldUseLaunchSchemeArgsEnv="YES" savedToolIdentifier="" useCustomWorkingDirectory="NO" debugDocumentVersioning="YES">
      <BuildableProductRunnable runnableDebuggingMode="0">
         {ref}
      </BuildableProductRunnable>
   </ProfileAction>
   <AnalyzeAction buildConfiguration="Debug">
   </AnalyzeAction>
   <ArchiveAction buildConfiguration="Release" revealArchiveInOrganizer="YES">
      <BuildableProductRunnable runnableDebuggingMode="0">
         {ref}
      </BuildableProductRunnable>
   </ArchiveAction>
</Scheme>
"""
    scheme_path = os.path.join(scheme_dir, f"{TARGET_NAME}.xcscheme")
    with open(scheme_path, "w") as fh:
        fh.write(scheme)
    print(f"Wrote {scheme_path}")


if __name__ == "__main__":
    main()

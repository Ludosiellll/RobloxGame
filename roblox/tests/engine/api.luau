--!strict
-- Создано tools/gen_api.luau из описания Roblox API. Руками не править.
local classes: { [string]: any } = {}
classes.Accessory = {
	base = "Accoutrement", create = true, service = false,
	props = { AccessoryType = "#AccessoryType|" },
	defaults = { AccessoryType = "Unknown", ClassName = "Accessory", Name = "Accessory" },
}
classes.AccessoryDescription = {
	base = "Instance", create = true, service = false,
	methods = { GetAppliedInstance = "|" },
	props = { AccessoryType = "#AccessoryType|", AssetId = "number|", Instance = "@Instance|", IsLayered = "boolean|", Order = "number|", Position = "Vector3|", Puffiness = "number|d", Rotation = "Vector3|", Scale = "Vector3|" },
	defaults = { AccessoryType = "Unknown", AssetId = "0", ClassName = "AccessoryDescription", IsLayered = "false", Name = "AccessoryDescription", Order = "0", Position = "0,0,0", Puffiness = "1", Rotation = "0,0,0", Sandboxed = "false", Scale = "1,1,1", SourceAssetId = "-1" },
}
classes.Accoutrement = {
	base = "Instance", create = true, service = false,
	props = { AttachmentForward = "Vector3|n", AttachmentPoint = "CFrame|", AttachmentPos = "Vector3|n", AttachmentRight = "Vector3|n", AttachmentUp = "Vector3|n" },
	defaults = { AttachmentPoint = "0,0,0,1,0,0,0,1,0,0,0,1", ClassName = "Accoutrement", Name = "Accoutrement", Sandboxed = "false", SourceAssetId = "-1" },
}
classes.Actor = {
	base = "Model", create = true, service = false,
	methods = { BindToMessage = "string,Function|", BindToMessageParallel = "string,Function|", SendMessage = "string,Tuple|" },
	defaults = { ClassName = "Actor", Name = "Actor" },
}
classes.AlignOrientation = {
	base = "Constraint", create = true, service = false,
	props = { AlignType = "#AlignType|", CFrame = "CFrame|", LookAtPosition = "Vector3|n", MaxAngularVelocity = "number|", MaxTorque = "number|", Mode = "#OrientationAlignmentMode|", PrimaryAxis = "Vector3|n", PrimaryAxisOnly = "boolean|", ReactionTorqueEnabled = "boolean|", Responsiveness = "number|", RigidityEnabled = "boolean|", SecondaryAxis = "Vector3|n" },
	defaults = { AlignType = "AllAxes", CFrame = "0,0,0,1,0,0,0,1,0,0,0,1", ClassName = "AlignOrientation", Color = "23", Enabled = "true", MaxAngularVelocity = "inf", MaxTorque = "10000", Mode = "TwoAttachment", Name = "AlignOrientation", PrimaryAxisOnly = "false", ReactionTorqueEnabled = "false", Responsiveness = "10", RigidityEnabled = "false", Sandboxed = "false", SourceAssetId = "-1", Visible = "false" },
}
classes.AlignPosition = {
	base = "Constraint", create = true, service = false,
	props = { ApplyAtCenterOfMass = "boolean|", ForceLimitMode = "#ForceLimitMode|", ForceRelativeTo = "#ActuatorRelativeTo|", MaxAxesForce = "Vector3|", MaxForce = "number|", MaxVelocity = "number|", Mode = "#PositionAlignmentMode|", Position = "Vector3|", ReactionForceEnabled = "boolean|", Responsiveness = "number|", RigidityEnabled = "boolean|" },
	defaults = { ApplyAtCenterOfMass = "false", ClassName = "AlignPosition", Color = "194", Enabled = "true", ForceLimitMode = "Magnitude", ForceRelativeTo = "World", MaxAxesForce = "10000,10000,10000", MaxForce = "10000", MaxVelocity = "inf", Mode = "TwoAttachment", Name = "AlignPosition", Position = "0,0,0", ReactionForceEnabled = "false", Responsiveness = "10", RigidityEnabled = "false", Sandboxed = "false", SourceAssetId = "-1", Visible = "false" },
}
classes.AnalyticsService = {
	base = "Instance", create = false, service = true,
	methods = { FireCustomEvent = "@Instance,string,Variant|d", FireEvent = "string,Variant|d", FireInGameEconomyEvent = "@Instance,string,#AnalyticsEconomyAction,string,number,string,Variant,Variant|d", FireLogEvent = "@Instance,#AnalyticsLogLevel,string,Variant,Variant|d", FirePlayerProgressionEvent = "@Instance,string,#AnalyticsProgressionStatus,Variant,Variant,Variant|d", GetDurationLoggerTimestamp = "|", GetPlayerSegmentsAsync = "@Player|y", LogCustomEvent = "@Player,string,number?,Dictionary?|", LogEconomyEvent = "@Player,#AnalyticsEconomyFlowType,string,number,number,string,string?,Dictionary?|", LogFunnelStepEvent = "@Player,string,string?,number?,string?,Dictionary?|", LogJourneyEvent = "@Player,string,string,string?,Dictionary?|", LogOnboardingFunnelStepEvent = "@Player,number,string?,Dictionary?|", LogProgressionCompleteEvent = "@Player,string,number,string?,Dictionary?|", LogProgressionEvent = "@Player,string,#AnalyticsProgressionType,number,string?,Dictionary?|", LogProgressionFailEvent = "@Player,string,number,string?,Dictionary?|", LogProgressionStartEvent = "@Player,string,number,string?,Dictionary?|" },
	props = { ApiKey = "string|swd" },
	defaults = { ClassName = "AnalyticsService", Name = "AnalyticsService" },
}
classes.AngularVelocity = {
	base = "Constraint", create = true, service = false,
	props = { AngularVelocity = "Vector3|", MaxTorque = "number|", ReactionTorqueEnabled = "boolean|", RelativeTo = "#ActuatorRelativeTo|" },
	defaults = { AngularVelocity = "0,0,0", ClassName = "AngularVelocity", Color = "23", Enabled = "true", MaxTorque = "0", Name = "AngularVelocity", ReactionTorqueEnabled = "false", RelativeTo = "World", Sandboxed = "false", SourceAssetId = "-1", Visible = "false" },
}
classes.Animation = {
	base = "Instance", create = true, service = false,
	props = { AnimationContent = "Content|", AnimationId = "ContentId|" },
	defaults = { AnimationId = "", ClassName = "Animation", Name = "Animation", Sandboxed = "false", SourceAssetId = "-1" },
}
classes.AnimationClip = {
	base = "Instance", create = false, service = false,
	props = { Guid = "string|swn", Length = "number|nr", Loop = "boolean|", Priority = "#AnimationPriority|" },
	defaults = { ClassName = "AnimationClip", Name = "AnimationClip" },
}
classes.AnimationClipProvider = {
	base = "Instance", create = false, service = true,
	methods = { AddAnimatedImageClipAsync = "Content,string,Array|y", GetAnimatedImageClipFramesAsync = "Content,string|y", GetAnimatedImageClipsAsync = "Content|y", GetAnimatedImageClipsChangedSignal = "Content|", GetAnimatedImageFrameIndexAtTimeAsync = "Content,string,number|y", GetAnimationClip = "ContentId|sd", GetAnimationClipAsync = "ContentId|y", GetAnimationClipById = "number,boolean|sd", GetAnimationNodeDefinition = "#AnimationNodeType|s", GetAnimationNodeTypes = "|s", GetAnimationValueNodeDefinition = "#AnimationValueNodeType|s", GetAnimationValueNodeTypes = "|s", GetAnimations = "number|yd", GetAnimationsAsync = "number|y", GetClipEvaluatorAsync = "ContentId|y", GetMemStats = "|s", RegisterActiveAnimationClip = "@AnimationClip|", RegisterAnimationClip = "@AnimationClip|", ReloadAnimationClipAsync = "ContentId|sy" },
	defaults = { ClassName = "AnimationClipProvider", Name = "AnimationClipProvider" },
}
classes.AnimationConstraint = {
	base = "Constraint", create = true, service = false,
	props = { AngularDamping = "number|", AngularStrength = "number|", C0 = "CFrame|ndr", C1 = "CFrame|ndr", EnableSkinning = "boolean|sw", IsKinematic = "boolean|", LinearDamping = "number|", LinearStrength = "number|", MaxForce = "number|", MaxTorque = "number|", Part0 = "@BasePart|ndr", Part1 = "@BasePart|ndr", Transform = "CFrame|" },
	defaults = { ClassName = "AnimationConstraint", Color = "23", Enabled = "true", IsKinematic = "false", MaxForce = "10000", MaxTorque = "10000", Name = "AnimationConstraint", Sandboxed = "false", SourceAssetId = "-1", Transform = "0,0,0,1,0,0,0,1,0,0,0,1", Visible = "false" },
}
classes.AnimationController = {
	base = "Instance", create = true, service = false,
	methods = { GetPlayingAnimationTracks = "|d", LoadAnimation = "@Animation|d" },
	events = { AnimationPlayed = "d" },
	defaults = { ClassName = "AnimationController", Name = "AnimationController", Sandboxed = "false", SourceAssetId = "-1" },
}
classes.AnimationTrack = {
	base = "Instance", create = false, service = false,
	methods = { AdjustSpeed = "number?|", AdjustWeight = "number?,number?|", GetDebugData = "|s", GetInternalDebugData = "|", GetMarkerReachedSignal = "string|", GetParameter = "string|", GetParameterDefaults = "|", GetTargetInstance = "string|", GetTargetNames = "|", GetTimeOfKeyframe = "string|", Play = "number?,number?,number?|", ResetGraph = "|s", SetParameter = "string,Variant|", SetTargetInstance = "string,@Instance|", Stop = "number?|", UpdateGraphNodeDefinition = "string,@Instance|s", UpdateGraphNodeProperty = "string,string,Variant,string?|s" },
	events = { DidLoop = "", Ended = "", KeyframeReached = "", ParameterChanged = "s", Stopped = "" },
	props = { Animation = "@Animation|nr", IsPlaying = "boolean|nr", Length = "number|nr", Looped = "boolean|", Priority = "#AnimationPriority|", Speed = "number|nr", TimePosition = "number|n", WeightCurrent = "number|nr", WeightTarget = "number|nr" },
	defaults = { ClassName = "AnimationTrack", Name = "AnimationTrack" },
}
classes.Animator = {
	base = "Instance", create = true, service = false,
	methods = { ApplyJointVelocities = "Variant|", GetPlayingAnimationTracks = "|", GetPlayingAnimationTracksCoreScript = "|s", GetTrackByAnimationId = "ContentId|", LoadAnimation = "@Animation|", LoadAnimationCoreScript = "@Animation|s", LoadStreamAnimation = "@TrackerStreamAnimation|s", LoadStreamAnimationForSelfieView_deprecated = "@TrackerStreamAnimation,@Player|s", LoadStreamAnimationV2 = "@TrackerStreamAnimation,@Player?,boolean?,boolean?|s", RegisterEvaluationParallelCallback = "Function|", StepAnimations = "number|", StepAnimationsInternal = "number,Dictionary|s", SynchronizeWith = "@Animator|s" },
	events = { AnimationPlayed = "", AnimationPlayedCoreScript = "s", AnimationStreamTrackPlayed = "s" },
	props = { EvaluationThrottled = "boolean|nr", PreferLodEnabled = "boolean|", RootMotion = "CFrame|nr", RootMotionWeight = "number|nr" },
	defaults = { ClassName = "Animator", Name = "Animator", PreferLodEnabled = "true", Sandboxed = "false", SourceAssetId = "-1" },
}
classes.ArcHandles = {
	base = "HandlesBase", create = true, service = false,
	events = { MouseButton1Down = "", MouseButton1Up = "", MouseDrag = "", MouseEnter = "", MouseLeave = "" },
	props = { Axes = "Axes|" },
	defaults = { ClassName = "ArcHandles", Color3 = "0.0509804,0.411765,0.67451", Name = "ArcHandles", Sandboxed = "false", SourceAssetId = "-1", Transparency = "0", Visible = "true" },
}
classes.AssetService = {
	base = "Instance", create = false, service = true,
	methods = { CachePartOperationsAsync = "Array|sy", CanEditAssetAsync = "Content|sy", ComposeDecalAsync = "@Decal,Array|y", CreateAssetAsync = "@Object,#AssetType,Dictionary?|y", CreateAssetVersionAsync = "@Object,#AssetType,number,Dictionary?|y", CreateDataModelContentAsync = "Content,Dictionary?|y", CreateDecalAsync = "Dictionary|y", CreateEditableImage = "Dictionary?|", CreateEditableImageAsync = "Content,Dictionary?|y", CreateEditableImageFromDownloadAsync = "string|sy", CreateEditableMesh = "Dictionary?|", CreateEditableMeshAsync = "Content,Dictionary?|y", CreateMeshPartAsync = "Content,Dictionary?|y", CreatePlaceAsync = "string,number,string?|y", CreatePlaceInPlayerInventoryAsync = "@Instance,string,number,string?|y", CreatePlatformContentAsync = "@Object,#AssetType,Dictionary?|y", CreateSurfaceAppearanceAsync = "Dictionary|y", CreateTextContentAsync = "string|sy", CreateTextureAsync = "Dictionary|y", DeserializeInstance = "string|s", FetchAssetWithFormat = "ContentId,string,Dictionary?|sy", GetAssetIdsForPackage = "number|yd", GetAssetIdsForPackageAsync = "number|y", GetAudioMetadataAsync = "Array|y", GetBundleDetailsAsync = "number|y", GetComposedDecalLayers = "@Decal|", GetCreatorAssetID = "number|yd", GetGamePlacesAsync = "|y", GetLatestVersionUriAsync = "Content|y", GetOpaqueContentMetadataMap = "Content|s", LoadAssetAsync = "number|y", PromptCreatePlatformContentAsync = "@Player,@Object,#AssetType|y", PromptImportAnimationClipFromVideoAsync = "@Player,Function|y", ReadImageContentAsync = "Content|sy", ReadTextContentAsync = "Content|sy", SavePlaceAsync = "Dictionary?|y", SearchAudio = "@AudioSearchParams|yd", SearchAudioAsync = "@AudioSearchParams|y" },
	events = { AudioMetadataFailedResponse = "s", AudioMetadataRequest = "s", AudioMetadataResponse = "s", OpenPublishResultModal = "s" },
	props = { AllowInsertFreeAssets = "boolean|sw" },
	defaults = { AllowInsertFreeAssets = "false", ClassName = "AssetService", Name = "AssetService", Sandboxed = "false", SourceAssetId = "-1" },
}
classes.Atmosphere = {
	base = "Instance", create = true, service = false,
	props = { Color = "Color3|", Decay = "Color3|", Density = "number|", Glare = "number|", Haze = "number|", Offset = "number|", StartDistance = "number|" },
	defaults = { ClassName = "Atmosphere", Color = "0.7843,0.6667,0.4235", Decay = "0.3608,0.2353,0.0549", Density = "0.395", Glare = "0", Haze = "0", Name = "Atmosphere", Offset = "0", Sandboxed = "false", SourceAssetId = "-1" },
}
classes.Attachment = {
	base = "Instance", create = true, service = false,
	methods = { GetAxis = "|d", GetConstraints = "|", GetSecondaryAxis = "|d", SetAxis = "Vector3|d", SetSecondaryAxis = "Vector3|d" },
	props = { Axis = "Vector3|n", CFrame = "CFrame|", Orientation = "Vector3|n", Position = "Vector3|n", Rotation = "Vector3|nd", SecondaryAxis = "Vector3|n", Visible = "boolean|", WorldAxis = "Vector3|n", WorldCFrame = "CFrame|n", WorldOrientation = "Vector3|n", WorldPosition = "Vector3|n", WorldRotation = "Vector3|ndr", WorldSecondaryAxis = "Vector3|n" },
	defaults = { CFrame = "0,0,0,1,0,0,0,1,0,0,0,1", ClassName = "Attachment", Name = "Attachment", Sandboxed = "false", SourceAssetId = "-1", Visible = "false" },
}
classes.AvatarBodyRules = {
	base = "Instance", create = true, service = false,
	props = { AppearanceMode = "#AvatarSettingsAppearanceMode|swd", AvatarType = "#GameAvatarType|", BuildMode = "#AvatarSettingsBuildMode|", CustomBodyBundleId = "number|swd", CustomBodyType = "#AvatarSettingsCustomBodyType|swd", CustomBodyTypeScale = "NumberRange|swd", CustomBuildBodyType = "NumberRange|", CustomBuildHead = "NumberRange|", CustomBuildHeight = "NumberRange|", CustomBuildProportions = "NumberRange|", CustomBuildWidth = "NumberRange|", CustomEyebrowEnabled = "boolean|swd", CustomEyebrowId = "number|swd", CustomEyelashEnabled = "boolean|swd", CustomEyelashId = "number|swd", CustomFaceEnabled = "boolean|swd", CustomFaceId = "number|swd", CustomHeadEnabled = "boolean|swd", CustomHeadId = "number|swd", CustomHeadScale = "NumberRange|swd", CustomHeight = "NumberRange|swd", CustomHeightScale = "NumberRange|swd", CustomLeftArmEnabled = "boolean|swd", CustomLeftArmId = "number|swd", CustomLeftLegEnabled = "boolean|swd", CustomLeftLegId = "number|swd", CustomMoodEnabled = "boolean|swd", CustomMoodId = "number|swd", CustomProportionsScale = "NumberRange|swd", CustomRightArmEnabled = "boolean|swd", CustomRightArmId = "number|swd", CustomRightLegEnabled = "boolean|swd", CustomRightLegId = "number|swd", CustomTorsoEnabled = "boolean|swd", CustomTorsoId = "number|swd", CustomWidthScale = "NumberRange|swd", CustomWorldHeight = "NumberRange|", HeadOverride = "number|n", KeepPlayerHead = "boolean|swd", LeftArmOverride = "number|n", LeftLegOverride = "number|n", RightArmOverride = "number|n", RightLegOverride = "number|n", ScaleMode = "#AvatarSettingsScaleMode|", TorsoOverride = "number|n" },
	defaults = { AppearanceMode = "PlayerChoice", BuildMode = "PlayerChoice", ClassName = "AvatarBodyRules", CustomBodyBundleId = "0", CustomBodyType = "AvatarReference", CustomBodyTypeScale = "0,1", CustomEyebrowEnabled = "false", CustomEyebrowId = "0", CustomEyelashEnabled = "false", CustomEyelashId = "0", CustomFaceEnabled = "false", CustomFaceId = "0", CustomHeadEnabled = "false", CustomHeadId = "0", CustomHeadScale = "0.95,1", CustomHeight = "5.5,5.5", CustomHeightScale = "0.9,1.05", CustomLeftArmEnabled = "false", CustomLeftArmId = "0", CustomLeftLegEnabled = "false", CustomLeftLegId = "0", CustomMoodEnabled = "false", CustomMoodId = "0", CustomProportionsScale = "0,1", CustomRightArmEnabled = "false", CustomRightArmId = "0", CustomRightLegEnabled = "false", CustomRightLegId = "0", CustomTorsoEnabled = "false", CustomTorsoId = "0", CustomWidthScale = "0.7,1", KeepPlayerHead = "true", Name = "AvatarBodyRules", Sandboxed = "false", ScaleMode = "PlayerChoice", SourceAssetId = "-1" },
}
classes.AvatarClothingRules = {
	base = "Instance", create = true, service = false,
	methods = { WillLimitLayeredAccessoryAsync = "@Humanoid,@Accoutrement|sy" },
	props = { ClassicPantsOverride = "number|n", ClassicShirtOverride = "number|n", ClassicTShirtOverride = "number|n", ClothingMode = "#AvatarSettingsClothingMode|", CustomClassicPantsAccessoryEnabled = "boolean|swd", CustomClassicPantsAccessoryId = "number|swd", CustomClassicShirtsAccessoryEnabled = "boolean|swd", CustomClassicShirtsAccessoryId = "number|swd", CustomClassicTShirtsAccessoryEnabled = "boolean|swd", CustomClassicTShirtsAccessoryId = "number|swd", CustomClothingMode = "#AvatarSettingsCustomClothingMode|swd", CustomDressSkirtAccessoryEnabled = "boolean|swd", CustomDressSkirtAccessoryId = "number|swd", CustomJacketAccessoryEnabled = "boolean|swd", CustomJacketAccessoryId = "number|swd", CustomLeftShoesAccessoryEnabled = "boolean|swd", CustomLeftShoesAccessoryId = "number|swd", CustomPantsAccessoryEnabled = "boolean|swd", CustomPantsAccessoryId = "number|swd", CustomRightShoesAccessoryEnabled = "boolean|swd", CustomRightShoesAccessoryId = "number|swd", CustomShirtAccessoryEnabled = "boolean|swd", CustomShirtAccessoryId = "number|swd", CustomShortsAccessoryEnabled = "boolean|swd", CustomShortsAccessoryId = "number|swd", CustomSweaterAccessoryEnabled = "boolean|swd", CustomSweaterAccessoryId = "number|swd", CustomTShirtAccessoryEnabled = "boolean|swd", CustomTShirtAccessoryId = "number|swd", DressSkirtAccessoryOverride = "number|n", JacketAccessoryOverride = "number|n", LeftShoeAccessoryOverride = "number|n", LimitBounds = "Vector3|", PantsAccessoryOverride = "number|n", RightShoeAccessoryOverride = "number|n", ShirtAccessoryOverride = "number|n", ShortsAccessoryOverride = "number|n", SweaterAccessoryOverride = "number|n", TShirtAccessoryOverride = "number|n" },
	defaults = { ClassName = "AvatarClothingRules", ClothingMode = "PlayerChoice", CustomClassicPantsAccessoryEnabled = "false", CustomClassicPantsAccessoryId = "0", CustomClassicShirtsAccessoryEnabled = "false", CustomClassicShirtsAccessoryId = "0", CustomClassicTShirtsAccessoryEnabled = "false", CustomClassicTShirtsAccessoryId = "0", CustomClothingMode = "PlayerChoice", CustomDressSkirtAccessoryEnabled = "false", CustomDressSkirtAccessoryId = "0", CustomJacketAccessoryEnabled = "false", CustomJacketAccessoryId = "0", CustomLeftShoesAccessoryEnabled = "false", CustomLeftShoesAccessoryId = "0", CustomPantsAccessoryEnabled = "false", CustomPantsAccessoryId = "0", CustomRightShoesAccessoryEnabled = "false", CustomRightShoesAccessoryId = "0", CustomShirtAccessoryEnabled = "false", CustomShirtAccessoryId = "0", CustomShortsAccessoryEnabled = "false", CustomShortsAccessoryId = "0", CustomSweaterAccessoryEnabled = "false", CustomSweaterAccessoryId = "0", CustomTShirtAccessoryEnabled = "false", CustomTShirtAccessoryId = "0", LimitBounds = "0,0,0", Name = "AvatarClothingRules", Sandboxed = "false", SourceAssetId = "-1" },
}
classes.AvatarRules = {
	base = "Instance", create = true, service = false,
	props = { AvatarType = "#GameAvatarType|swd" },
	defaults = { AvatarType = "R15", ClassName = "AvatarRules", Name = "AvatarRules", Sandboxed = "false", SourceAssetId = "-1" },
}
classes.BackpackItem = {
	base = "Model", create = false, service = false,
	props = { TextureContent = "Content|", TextureId = "ContentId|" },
	defaults = { ClassName = "BackpackItem", Name = "BackpackItem" },
}
classes.BadgeService = {
	base = "Instance", create = false, service = true,
	methods = { AwardBadge = "number,number|yd", AwardBadgeAsync = "number,number|y", CheckUserBadgesAsync = "number,Array|yd", GetBadgeInfoAsync = "number|y", GetUserBadgesAsync = "number,Array|y", IsDisabled = "number|yd", IsLegal = "number|yd", UserHasBadge = "number,number|yd", UserHasBadgeAsync = "number,number|y" },
	events = { BadgeAwarded = "s", OnBadgeAwarded = "s" },
	defaults = { ClassName = "BadgeService", Name = "BadgeService" },
}
classes.BallSocketConstraint = {
	base = "Constraint", create = true, service = false,
	props = { EnableSkinning = "boolean|sw", LimitsEnabled = "boolean|", MaxFrictionTorque = "number|", Radius = "number|", Restitution = "number|", TwistLimitsEnabled = "boolean|", TwistLowerAngle = "number|", TwistUpperAngle = "number|", UpperAngle = "number|" },
	defaults = { ClassName = "BallSocketConstraint", Color = "1009", Enabled = "true", LimitsEnabled = "false", Name = "BallSocketConstraint", Radius = "0.15", Restitution = "0", Sandboxed = "false", SourceAssetId = "-1", TwistLimitsEnabled = "false", TwistLowerAngle = "-45", TwistUpperAngle = "45", UpperAngle = "45", Visible = "false" },
}
classes.BasePart = {
	base = "PVInstance", create = false, service = false,
	methods = { AngularAccelerationToTorque = "Vector3,Vector3?|", ApplyAngularImpulse = "Vector3|", ApplyImpulse = "Vector3|", ApplyImpulseAtPosition = "Vector3,Vector3|", BindToCollisionSummaries = "Function|", BreakJoints = "|d", CanCollideWith = "@BasePart|", CanSetNetworkOwnership = "|", GetClosestPointOnSurface = "Vector3|", GetConnectedParts = "boolean?|", GetJoints = "|", GetMass = "|", GetNetworkOwner = "|", GetNetworkOwnershipAuto = "|", GetNoCollisionConstraints = "|", GetPhysicsCost = "|s", GetRenderCFrame = "|d", GetRootPart = "|d", GetTouchingParts = "|", GetVelocityAtPosition = "Vector3|", IntersectAsync = "Instances,#CollisionFidelity?,#RenderFidelity?|y", IsGrounded = "|", MakeJoints = "|d", Resize = "#NormalId,number|", SetNetworkOwner = "@Player?|", SetNetworkOwnershipAuto = "|", SubtractAsync = "Instances,#CollisionFidelity?,#RenderFidelity?|y", TorqueToAngularAcceleration = "Vector3,Vector3?|", UnionAsync = "Instances,#CollisionFidelity?,#RenderFidelity?|y", breakJoints = "|d", getMass = "|d", makeJoints = "|d", resize = "#NormalId,number|d" },
	events = { LocalSimulationTouched = "d", OutfitChanged = "d", StoppedTouching = "d", TouchEnded = "", Touched = "" },
	props = { Anchored = "boolean|", AssemblyAngularVelocity = "Vector3|n", AssemblyCenterOfMass = "Vector3|nr", AssemblyLinearVelocity = "Vector3|n", AssemblyMass = "number|nr", AssemblyRootPart = "@BasePart|nr", AudioCanCollide = "boolean|", BackParamA = "number|d", BackParamB = "number|d", BackSurface = "#SurfaceType|", BackSurfaceInput = "#InputType|d", BottomParamA = "number|d", BottomParamB = "number|d", BottomSurface = "#SurfaceType|", BottomSurfaceInput = "#InputType|d", BrickColor = "BrickColor|n", CFrame = "CFrame|", CanCollide = "boolean|", CanQuery = "boolean|", CanTouch = "boolean|", CastShadow = "boolean|", CenterOfMass = "Vector3|nr", CollisionGroup = "string|n", CollisionGroupId = "number|nd", Color = "Color3|n", CurrentPhysicalProperties = "PhysicalProperties|nr", CustomPhysicalProperties = "PhysicalProperties|", Elasticity = "number|nd", EnableFluidForces = "boolean|", ExtentsCFrame = "CFrame|nr", ExtentsSize = "Vector3|nr", Friction = "number|nd", FrontParamA = "number|d", FrontParamB = "number|d", FrontSurface = "#SurfaceType|", FrontSurfaceInput = "#InputType|d", LeftParamA = "number|d", LeftParamB = "number|d", LeftSurface = "#SurfaceType|", LeftSurfaceInput = "#InputType|d", LocalTransparencyModifier = "number|n", Locked = "boolean|", Mass = "number|nr", Massless = "boolean|", Material = "#Material|", MaterialVariant = "string|n", Orientation = "Vector3|n", PivotOffset = "CFrame|", Position = "Vector3|n", ReceiveAge = "number|nr", Reflectance = "number|", ResizeIncrement = "number|nr", ResizeableFaces = "Faces|nr", RightParamA = "number|d", RightParamB = "number|d", RightSurface = "#SurfaceType|", RightSurfaceInput = "#InputType|d", RootPriority = "number|", RotVelocity = "Vector3|d", Rotation = "Vector3|n", Size = "Vector3|n", SpecificGravity = "number|ndr", TopParamA = "number|d", TopParamB = "number|d", TopSurface = "#SurfaceType|", TopSurfaceInput = "#InputType|d", Transparency = "number|", Velocity = "Vector3|d", brickColor = "BrickColor|nd" },
	defaults = { ClassName = "BasePart", Name = "BasePart" },
}
classes.BasePlayerGui = {
	base = "Instance", create = false, service = false,
	methods = { GetGuiObjectsAtPosition = "number,number|", GetGuiObjectsInCircle = "Vector2,number|s" },
	defaults = { ClassName = "BasePlayerGui", Name = "BasePlayerGui" },
}
classes.BaseRemoteEvent = {
	base = "Instance", create = false, service = false,
	defaults = { ClassName = "BaseRemoteEvent", Name = "BaseRemoteEvent" },
}
classes.BaseScript = {
	base = "LuaSourceContainer", create = false, service = false,
	props = { Disabled = "boolean|", Enabled = "boolean|n", LinkedSource = "ContentId|d", RunContext = "#RunContext|" },
	defaults = { ClassName = "BaseScript", Name = "BaseScript" },
}
classes.BaseWrap = {
	base = "Instance", create = false, service = false,
	methods = { GetCageOffset = "|s", GetFaces = "#CageType|s", GetUVs = "#CageType|s", GetVertices = "#CageType|s", IsHSRReady = "|s", ModifyVertices = "#CageType,Array|s" },
	events = { VerticesModified = "s" },
	props = { CageMeshContent = "Content|", CageMeshId = "ContentId|", CageOrigin = "CFrame|", CageOriginWorld = "CFrame|nr", HSRAssetId = "ContentId|sw", HSRContent = "Content|sw", ImportOrigin = "CFrame|", ImportOriginWorld = "CFrame|nr" },
	defaults = { ClassName = "BaseWrap", Name = "BaseWrap" },
}
classes.Beam = {
	base = "Instance", create = true, service = false,
	methods = { SetTextureOffset = "number?|" },
	props = { Attachment0 = "@Attachment|", Attachment1 = "@Attachment|", Brightness = "number|", Color = "ColorSequence|", CurveSize0 = "number|", CurveSize1 = "number|", Enabled = "boolean|", FaceCamera = "boolean|", LightEmission = "number|", LightInfluence = "number|", LocalTransparencyModifier = "number|n", Segments = "number|", Texture = "ContentId|", TextureContent = "Content|", TextureLength = "number|", TextureMode = "#TextureMode|", TextureSpeed = "number|", Transparency = "NumberSequence|", Width0 = "number|", Width1 = "number|", ZOffset = "number|" },
	defaults = { Brightness = "1", ClassName = "Beam", Color = "0,1,1,1;1,1,1,1", CurveSize0 = "0", CurveSize1 = "0", Enabled = "true", FaceCamera = "false", LightEmission = "0", LightInfluence = "0", Name = "Beam", Sandboxed = "false", Segments = "10", SourceAssetId = "-1", Texture = "", TextureLength = "1", TextureMode = "Stretch", TextureSpeed = "1", Transparency = "0,0.5,0;1,0.5,0", Width0 = "1", Width1 = "1", ZOffset = "0" },
}
classes.BevelMesh = {
	base = "DataModelMesh", create = false, service = false,
	defaults = { ClassName = "BevelMesh", Name = "BevelMesh" },
}
classes.BillboardGui = {
	base = "LayerCollector", create = true, service = false,
	methods = { GetScreenSpaceBounds = "|s" },
	props = { Active = "boolean|", Adornee = "@Instance|", AlwaysOnTop = "boolean|", Brightness = "number|", ClipsDescendants = "boolean|", CurrentDistance = "number|nr", DistanceLowerLimit = "number|d", DistanceStep = "number|n", DistanceUpperLimit = "number|d", ExtentsOffset = "Vector3|", ExtentsOffsetWorldSpace = "Vector3|", LightInfluence = "number|", MaxDistance = "number|", PlayerToHideFrom = "@Instance|", Size = "UDim2|", SizeOffset = "Vector2|", StudsOffset = "Vector3|", StudsOffsetWorldSpace = "Vector3|" },
	defaults = { Active = "false", AlwaysOnTop = "false", AutoLocalize = "true", Brightness = "1", ClassName = "BillboardGui", ClipsDescendants = "false", DistanceLowerLimit = "0", DistanceUpperLimit = "-1", Enabled = "true", ExtentsOffset = "0,0,0", ExtentsOffsetWorldSpace = "0,0,0", LightInfluence = "0", MaxDistance = "inf", Name = "BillboardGui", ResetOnSpawn = "true", Sandboxed = "false", SelectionBehaviorDown = "Escape", SelectionBehaviorLeft = "Escape", SelectionBehaviorRight = "Escape", SelectionBehaviorUp = "Escape", SelectionGroup = "false", Size = "0,0,0,0", SizeOffset = "0,0", SourceAssetId = "-1", StudsOffset = "0,0,0", StudsOffsetWorldSpace = "0,0,0", ZIndexBehavior = "Global" },
}
classes.BindableEvent = {
	base = "Instance", create = true, service = false,
	methods = { Fire = "Tuple|" },
	events = { Event = "" },
	defaults = { ClassName = "BindableEvent", Name = "BindableEvent", Sandboxed = "false", SourceAssetId = "-1" },
}
classes.BindableFunction = {
	base = "Instance", create = true, service = false,
	callbacks = { OnInvoke = "" },
	methods = { Invoke = "Tuple|y" },
	defaults = { ClassName = "BindableFunction", Name = "BindableFunction", Sandboxed = "false", SourceAssetId = "-1" },
}
classes.BlockMesh = {
	base = "BevelMesh", create = true, service = false,
	defaults = { ClassName = "BlockMesh", Name = "BlockMesh", Offset = "0,0,0", Sandboxed = "false", Scale = "1,1,1", SourceAssetId = "-1", VertexColor = "1,1,1" },
}
classes.BloomEffect = {
	base = "PostEffect", create = true, service = false,
	props = { Intensity = "number|", Size = "number|", Threshold = "number|" },
	defaults = { ClassName = "BloomEffect", Enabled = "true", Intensity = "0.4", Name = "BloomEffect", Sandboxed = "false", Size = "24", SourceAssetId = "-1", Threshold = "0.95" },
}
classes.BlurEffect = {
	base = "PostEffect", create = true, service = false,
	props = { Size = "number|" },
	defaults = { ClassName = "BlurEffect", Enabled = "true", Name = "BlurEffect", Sandboxed = "false", Size = "24", SourceAssetId = "-1" },
}
classes.BodyColors = {
	base = "CharacterAppearance", create = true, service = false,
	props = { HeadColor = "BrickColor|", HeadColor3 = "Color3|", LeftArmColor = "BrickColor|", LeftArmColor3 = "Color3|", LeftLegColor = "BrickColor|", LeftLegColor3 = "Color3|", RightArmColor = "BrickColor|", RightArmColor3 = "Color3|", RightLegColor = "BrickColor|", RightLegColor3 = "Color3|", TorsoColor = "BrickColor|", TorsoColor3 = "Color3|" },
	defaults = { ClassName = "BodyColors", HeadColor3 = "0.992157,0.917647,0.552941", LeftArmColor3 = "0.992157,0.917647,0.552941", LeftLegColor3 = "0.0509804,0.411765,0.67451", Name = "BodyColors", RightArmColor3 = "0.992157,0.917647,0.552941", RightLegColor3 = "0.0509804,0.411765,0.67451", Sandboxed = "false", SourceAssetId = "-1", TorsoColor3 = "0.156863,0.498039,0.278431" },
}
classes.BodyGyro = {
	base = "BodyMover", create = true, service = false,
	props = { CFrame = "CFrame|", D = "number|", MaxTorque = "Vector3|", P = "number|", cframe = "CFrame|nd", maxTorque = "Vector3|nd" },
	defaults = { CFrame = "0,0,0,1,0,0,0,1,0,0,0,1", ClassName = "BodyGyro", D = "500", MaxTorque = "400000,0,400000", Name = "BodyGyro", P = "3000", Sandboxed = "false", SourceAssetId = "-1" },
}
classes.BodyMover = {
	base = "Instance", create = false, service = false,
	defaults = { ClassName = "BodyMover", Name = "BodyMover" },
}
classes.BodyPosition = {
	base = "BodyMover", create = true, service = false,
	methods = { GetLastForce = "|", lastForce = "|d" },
	events = { ReachedTarget = "" },
	props = { D = "number|", MaxForce = "Vector3|", P = "number|", Position = "Vector3|", maxForce = "Vector3|nd", position = "Vector3|nd" },
	defaults = { ClassName = "BodyPosition", D = "1250", MaxForce = "4000,4000,4000", Name = "BodyPosition", P = "10000", Position = "0,50,0", Sandboxed = "false", SourceAssetId = "-1" },
}
classes.BodyVelocity = {
	base = "BodyMover", create = true, service = false,
	methods = { GetLastForce = "|", lastForce = "|" },
	props = { MaxForce = "Vector3|", P = "number|", Velocity = "Vector3|", maxForce = "Vector3|nd", velocity = "Vector3|nd" },
	defaults = { ClassName = "BodyVelocity", MaxForce = "4000,4000,4000", Name = "BodyVelocity", P = "1250", Sandboxed = "false", SourceAssetId = "-1", Velocity = "0,2,0" },
}
classes.Bone = {
	base = "Attachment", create = true, service = false,
	props = { Transform = "CFrame|n", TransformedCFrame = "CFrame|nr", TransformedWorldCFrame = "CFrame|nr" },
	defaults = { ClassName = "Bone", Name = "Bone" },
}
classes.BoolValue = {
	base = "ValueBase", create = true, service = false,
	events = { Changed = "", changed = "d" },
	props = { Value = "boolean|" },
	defaults = { ClassName = "BoolValue", Name = "BoolValue", Sandboxed = "false", SourceAssetId = "-1", Value = "false" },
}
classes.BoxHandleAdornment = {
	base = "HandleAdornment", create = true, service = false,
	props = { DoubleSided = "boolean|", Shading = "#AdornShading|", Size = "Vector3|" },
	defaults = { AdornCullingMode = "Automatic", AlwaysOnTop = "false", CFrame = "0,0,0,1,0,0,0,1,0,0,0,1", ClassName = "BoxHandleAdornment", Color3 = "0.0509804,0.411765,0.67451", Name = "BoxHandleAdornment", Sandboxed = "false", Shading = "Default", Size = "1,1,1", SizeRelativeOffset = "0,0,0", SourceAssetId = "-1", Transparency = "0", Visible = "true", ZIndex = "-1" },
}
classes.BrickColorValue = {
	base = "ValueBase", create = true, service = false,
	events = { Changed = "", changed = "d" },
	props = { Value = "BrickColor|" },
	defaults = { ClassName = "BrickColorValue", Name = "BrickColorValue", Sandboxed = "false", SourceAssetId = "-1", Value = "194" },
}
classes.CFrameValue = {
	base = "ValueBase", create = true, service = false,
	events = { Changed = "", changed = "d" },
	props = { Value = "CFrame|" },
	defaults = { ClassName = "CFrameValue", Name = "CFrameValue", Sandboxed = "false", SourceAssetId = "-1", Value = "0,0,0,1,0,0,0,1,0,0,0,1" },
}
classes.Camera = {
	base = "PVInstance", create = true, service = false,
	methods = { GetLargestCutoffDistance = "Instances|d", GetPanSpeed = "|d", GetPartsObscuringTarget = "Array,Instances|", GetRenderCFrame = "|", GetRoll = "|", GetTiltSpeed = "|d", Interpolate = "CFrame,CFrame,number|d", PanUnits = "number|d", ScreenPointToRay = "number,number,number?|", SetCameraPanMode = "#CameraPanMode?|d", SetImageServerView = "CFrame|s", SetRoll = "number|", TiltUnits = "number|d", ViewportPointToRay = "number,number,number?|", WorldToScreenPoint = "Vector3|", WorldToViewportPoint = "Vector3|", Zoom = "number|s", ZoomToExtents = "CFrame,Vector3|" },
	events = { FirstPersonTransition = "s", InterpolationFinished = "" },
	props = { CFrame = "CFrame|", CameraSubject = "@Instance|", CameraType = "#CameraType|", CoordinateFrame = "CFrame|nd", DiagonalFieldOfView = "number|n", FieldOfView = "number|", FieldOfViewMode = "#FieldOfViewMode|", Focus = "CFrame|", HeadLocked = "boolean|", HeadScale = "number|", MaxAxisFieldOfView = "number|n", NearPlaneZ = "number|nr", OrthographicMode = "#OrthographicMode|", OrthographicSize = "number|", ProjectionType = "#ProjectionType|", VRTiltAndRollEnabled = "boolean|", ViewStretch = "number|", ViewportSize = "Vector2|nr", focus = "CFrame|nd" },
	defaults = { CFrame = "0,20,20,1,0,-0,-0,0.707107,0.707107,0,-0.707107,0.707107", CameraType = "Fixed", ClassName = "Camera", FieldOfView = "70", FieldOfViewMode = "Vertical", Focus = "0,0,-5,1,0,0,0,1,0,0,0,1", HeadLocked = "true", HeadScale = "1", Name = "Camera", Sandboxed = "false", SourceAssetId = "-1", VRTiltAndRollEnabled = "false" },
}
classes.CanvasGroup = {
	base = "GuiObject", create = true, service = false,
	props = { GroupColor3 = "Color3|", GroupTransparency = "number|", ResolutionScale = "number|swn" },
	defaults = { Active = "false", AnchorPoint = "0,0", AutoLocalize = "true", AutomaticSize = "None", BackgroundColor3 = "0.639216,0.635294,0.647059", BackgroundTransparency = "0", BorderColor3 = "0.105882,0.164706,0.207843", BorderMode = "Outline", BorderSizePixel = "1", ClassName = "CanvasGroup", ClipsDescendants = "true", Draggable = "false", GroupColor3 = "1,1,1", GroupTransparency = "0", Interactable = "true", LayoutOrder = "0", Name = "CanvasGroup", Position = "0,0,0,0", Rotation = "0", Sandboxed = "false", Selectable = "false", SelectionBehaviorDown = "Escape", SelectionBehaviorLeft = "Escape", SelectionBehaviorRight = "Escape", SelectionBehaviorUp = "Escape", SelectionGroup = "false", SelectionOrder = "0", Size = "0,0,0,0", SizeConstraint = "RelativeXY", SourceAssetId = "-1", Visible = "true", ZIndex = "1" },
}
classes.CharacterAppearance = {
	base = "Instance", create = false, service = false,
	defaults = { ClassName = "CharacterAppearance", Name = "CharacterAppearance" },
}
classes.CharacterMesh = {
	base = "CharacterAppearance", create = true, service = false,
	props = { BaseTextureContent = "Content|", BaseTextureId = "number|", BodyPart = "#BodyPart|", MeshContent = "Content|", MeshId = "number|", OverlayTextureContent = "Content|", OverlayTextureId = "number|" },
	defaults = { BaseTextureId = "0", BodyPart = "Head", ClassName = "CharacterMesh", MeshId = "0", Name = "CharacterMesh", OverlayTextureId = "0", Sandboxed = "false", SourceAssetId = "-1" },
}
classes.Chat = {
	base = "Instance", create = false, service = true,
	methods = { CanUserChatAsync = "number|y", CanUsersChatAsync = "number,number|y", Chat = "@Instance,string,#ChatColor?|", ChatLocal = "@Instance,string,#ChatColor?|s", FilterStringAsync = "string,@Player,@Player|y", FilterStringForBroadcast = "string,@Player|y", FilterStringForPlayerAsync = "string,@Player|yd", GetShouldUseLuaChat = "|s", InvokeChatCallback = "#ChatCallbackType,Tuple|", ReconcileCommunicationAccess = "|s", RegisterChatCallback = "#ChatCallbackType,Function|", RequestModerationModeEnabled = "boolean|s", SetBubbleChatSettings = "Variant|" },
	events = { BubbleChatSettingsChanged = "s", Chatted = "", PlayerChatAvailabilityStatusChanged = "s", ReconcileCommunicationAccessCompleted = "s", TimeoutChatAttempt = "s" },
	props = { BubbleChatEnabled = "boolean|", IsAutoMigrated = "boolean|sw", LoadDefaultChat = "boolean|", ModerationMode = "string|swn" },
	defaults = { BubbleChatEnabled = "false", ClassName = "Chat", IsAutoMigrated = "false", LoadDefaultChat = "true", Name = "Chat", Sandboxed = "false", SourceAssetId = "-1" },
}
classes.ClickDetector = {
	base = "Instance", create = true, service = false,
	events = { MouseClick = "", MouseHoverEnter = "", MouseHoverLeave = "", RightMouseClick = "", mouseClick = "d" },
	props = { CursorIcon = "ContentId|", CursorIconContent = "Content|", MaxActivationDistance = "number|" },
	defaults = { ClassName = "ClickDetector", MaxActivationDistance = "32", Name = "ClickDetector", Sandboxed = "false", SourceAssetId = "-1" },
}
classes.Clothing = {
	base = "CharacterAppearance", create = false, service = false,
	props = { Color3 = "Color3|" },
	defaults = { ClassName = "Clothing", Name = "Clothing" },
}
classes.Clouds = {
	base = "Instance", create = true, service = false,
	props = { Color = "Color3|", Cover = "number|", Density = "number|", Enabled = "boolean|" },
	defaults = { ClassName = "Clouds", Color = "1,1,1", Cover = "0.5", Density = "0.7", Enabled = "true", Name = "Clouds", Sandboxed = "false", SourceAssetId = "-1" },
}
classes.CollectionService = {
	base = "Instance", create = false, service = true,
	methods = { AddTag = "@Instance,string|", CreateCollection = "string,@Instance?|", GetAllCollections = "|s", GetAllTags = "|", GetCollection = "string|d", GetCollections = "@Instance|", GetInstanceAddedSignal = "string|", GetInstanceRemovedSignal = "string|", GetTagAddedSignal = "@Instance|s", GetTagRemovedSignal = "@Instance|s", GetTagged = "string|", GetTags = "@Instance|", HasTag = "@Instance,string|", RemoveTag = "@Instance,string|" },
	events = { ItemAdded = "d", ItemRemoved = "d", TagAdded = "", TagRemoved = "" },
	defaults = { ClassName = "CollectionService", Name = "CollectionService", Sandboxed = "false", SourceAssetId = "-1" },
}
classes.Color3Value = {
	base = "ValueBase", create = true, service = false,
	events = { Changed = "", changed = "d" },
	props = { Value = "Color3|" },
	defaults = { ClassName = "Color3Value", Name = "Color3Value", Sandboxed = "false", SourceAssetId = "-1", Value = "0,0,0" },
}
classes.ColorCorrectionEffect = {
	base = "PostEffect", create = true, service = false,
	props = { Brightness = "number|", ColorLutContent = "Content|", ColorLutIntensity = "number|", Contrast = "number|", Saturation = "number|", TintColor = "Color3|" },
	defaults = { Brightness = "0", ClassName = "ColorCorrectionEffect", Contrast = "0", Enabled = "true", Name = "ColorCorrectionEffect", Sandboxed = "false", Saturation = "0", SourceAssetId = "-1", TintColor = "1,1,1" },
}
classes.CompressorSoundEffect = {
	base = "SoundEffect", create = true, service = false,
	props = { Attack = "number|", GainMakeup = "number|", Ratio = "number|", Release = "number|", SideChain = "@Instance|", Threshold = "number|" },
	defaults = { Attack = "0.1", ClassName = "CompressorSoundEffect", Enabled = "true", GainMakeup = "0", Name = "CompressorSoundEffect", Priority = "0", Ratio = "40", Release = "0.1", Sandboxed = "false", SourceAssetId = "-1", Threshold = "-40" },
}
classes.ConeHandleAdornment = {
	base = "HandleAdornment", create = true, service = false,
	props = { DoubleSided = "boolean|", Height = "number|", Hollow = "boolean|", Radius = "number|", Shading = "#AdornShading|" },
	defaults = { AdornCullingMode = "Automatic", AlwaysOnTop = "false", CFrame = "0,0,0,1,0,0,0,1,0,0,0,1", ClassName = "ConeHandleAdornment", Color3 = "0.0509804,0.411765,0.67451", Height = "2", Hollow = "false", Name = "ConeHandleAdornment", Radius = "0.5", Sandboxed = "false", Shading = "Default", SizeRelativeOffset = "0,0,0", SourceAssetId = "-1", Transparency = "0", Visible = "true", ZIndex = "-1" },
}
classes.Configuration = {
	base = "Instance", create = true, service = false,
	defaults = { ClassName = "Configuration", Name = "Configuration", Sandboxed = "false", SourceAssetId = "-1" },
}
classes.Constraint = {
	base = "Instance", create = false, service = false,
	methods = { GetDebugAppliedForce = "number|d", GetDebugAppliedTorque = "number|d" },
	props = { Active = "boolean|nr", Attachment0 = "@Attachment|", Attachment1 = "@Attachment|", Color = "BrickColor|", Enabled = "boolean|", Visible = "boolean|" },
	defaults = { ClassName = "Constraint", Name = "Constraint" },
}
classes.ContentProvider = {
	base = "Instance", create = false, service = true,
	methods = { GetAssetFetchStatus = "ContentId|", GetAssetFetchStatusChangedSignal = "ContentId|", GetDependencyContentIds = "@Instance|s", GetDetailedFailedRequests = "|s", GetFailedRequests = "|s", ListEncryptedAssets = "|", Preload = "ContentId|d", PreloadAsync = "Array,Function?|y", RegisterDefaultEncryptionKey = "string|", RegisterDefaultSessionKey = "string|", RegisterEncryptedAsset = "ContentId,string|", RegisterSessionEncryptedAsset = "ContentId,string|", SetBaseUrl = "string|s", UnregisterDefaultEncryptionKey = "|", UnregisterEncryptedAsset = "ContentId|" },
	events = { AssetFetchFailed = "" },
	props = { BaseUrl = "string|nr", RequestQueueSize = "number|nr" },
	defaults = { ClassName = "ContentProvider", Name = "ContentProvider" },
}
classes.ContextActionService = {
	base = "Instance", create = false, service = true,
	methods = { BindAction = "string,Function,boolean,Tuple|", BindActionAtPriority = "string,Function,boolean,number,Tuple|", BindActionToInputTypes = "string,Function,boolean,Tuple|d", BindActivate = "#UserInputType,Tuple|", BindCoreAction = "string,Function,boolean,Tuple|s", BindCoreActionAtPriority = "string,Function,boolean,number,Tuple|s", BindCoreActivate = "#UserInputType,Tuple|s", CallFunction = "string,#UserInputState,@Instance|s", FireActionButtonFoundSignal = "string,@Instance|s", GetAllBoundActionInfo = "|", GetAllBoundCoreActionInfo = "|s", GetBoundActionInfo = "string|", GetBoundCoreActionInfo = "string|s", GetButton = "string|y", GetCurrentLocalToolIcon = "|", GetInputContexts = "|s", GetInputSchemaKeyCodeTree = "|s", SetDescription = "string,string|", SetImage = "string,string|", SetPosition = "string,UDim2|", SetTitle = "string,string|", UnbindAction = "string|", UnbindActivate = "#UserInputType,#KeyCode?|", UnbindAllActions = "|", UnbindCoreAction = "string|s", UnbindCoreActivate = "#UserInputType,#KeyCode?|s" },
	events = { BoundActionAdded = "s", BoundActionChanged = "s", BoundActionRemoved = "s", GetActionButtonEvent = "s", InputContextsChanged = "s", LocalToolEquipped = "", LocalToolUnequipped = "", OpenInputActionManagerSignal = "s" },
	defaults = { ClassName = "ContextActionService", Name = "ContextActionService", Sandboxed = "false", SourceAssetId = "-1" },
}
classes.CornerWedgePart = {
	base = "BasePart", create = true, service = false,
	defaults = { Anchored = "false", AudioCanCollide = "true", BackParamA = "-0.5", BackParamB = "0.5", BackSurface = "Smooth", BackSurfaceInput = "NoInput", BottomParamA = "-0.5", BottomParamB = "0.5", BottomSurface = "Smooth", BottomSurfaceInput = "NoInput", CFrame = "0,0,0,1,0,0,0,1,0,0,0,1", CanCollide = "true", CanQuery = "true", CanTouch = "true", CastShadow = "true", ClassName = "CornerWedgePart", CollisionGroup = "Default", CollisionGroupId = "0", Color = "0.639216,0.635294,0.647059", EnableFluidForces = "true", FrontParamA = "-0.5", FrontParamB = "0.5", FrontSurface = "Smooth", FrontSurfaceInput = "NoInput", LeftParamA = "-0.5", LeftParamB = "0.5", LeftSurface = "Smooth", LeftSurfaceInput = "NoInput", Locked = "false", Massless = "false", Material = "Plastic", MaterialVariant = "", Name = "CornerWedgePart", PivotOffset = "0,0,0,1,0,0,0,1,0,0,0,1", Reflectance = "0", RightParamA = "-0.5", RightParamB = "0.5", RightSurface = "Smooth", RightSurfaceInput = "NoInput", RootPriority = "0", RotVelocity = "0,0,0", Sandboxed = "false", Size = "2,2,2", SourceAssetId = "-1", TopParamA = "-0.5", TopParamB = "0.5", TopSurface = "Smooth", TopSurfaceInput = "NoInput", Transparency = "0", Velocity = "0,0,0" },
}
classes.CylinderHandleAdornment = {
	base = "HandleAdornment", create = true, service = false,
	props = { Angle = "number|", DoubleSided = "boolean|", Height = "number|", InnerRadius = "number|", Radius = "number|", Shading = "#AdornShading|" },
	defaults = { AdornCullingMode = "Automatic", AlwaysOnTop = "false", Angle = "360", CFrame = "0,0,0,1,0,0,0,1,0,0,0,1", ClassName = "CylinderHandleAdornment", Color3 = "0.0509804,0.411765,0.67451", Height = "1", InnerRadius = "0", Name = "CylinderHandleAdornment", Radius = "1", Sandboxed = "false", Shading = "Default", SizeRelativeOffset = "0,0,0", SourceAssetId = "-1", Transparency = "0", Visible = "true", ZIndex = "-1" },
}
classes.CylinderMesh = {
	base = "BevelMesh", create = true, service = false,
	defaults = { ClassName = "CylinderMesh", Name = "CylinderMesh", Offset = "0,0,0", Sandboxed = "false", Scale = "1,1,1", SourceAssetId = "-1", VertexColor = "1,1,1" },
}
classes.DataModel = {
	base = "ServiceProvider", create = false, service = false,
	callbacks = { OnClose = "d" },
	methods = { BindToClose = "Function|", DefineFastFlag = "string,boolean|s", DefineFastInt = "string,number|s", DefineFastString = "string,string|s", GetEngineFeature = "string|s", GetFastFlag = "string|s", GetFastInt = "string|s", GetFastString = "string|s", GetJobsInfo = "|s", GetMessage = "|d", GetObjects = "ContentId|s", GetObjectsAllOrNone = "ContentId|s", GetObjectsAsync = "ContentId|sy", GetObjectsList = "Array|s", GetPioneerRootPlaceId = "|s", GetPioneerSource = "|s", GetPlaySessionId = "|s", GetRemoteBuildMode = "|d", GetVipServerNumericId = "|s", HttpGetAsync = "string,#HttpRequestType?|sy", HttpPostAsync = "string,string,string?,#HttpRequestType?|sy", InsertObjectsAndJoinIfLegacyAsync = "ContentId|sy", IsContentLoaded = "|s", IsGearTypeAllowed = "#GearType|d", IsLoaded = "|", IsPioneerApp = "|s", IsUniverseMetadataLoaded = "|s", Load = "ContentId|s", OpenLogsFolder = "|s", OpenScreenshotsFolder = "|s", OpenVideosFolder = "|s", SavePlace = "#SaveFilter?|yd", SetFastFlagForTesting = "string,boolean|s", SetFastIntForTesting = "string,number|s", SetFastStringForTesting = "string,string|s", SetFlagVersion = "string,number|s", SetIsLoaded = "boolean,number?|s", SetPlaceId = "number|s", SetUniverseId = "number|s", Shutdown = "|s", getGameTime = "|s" },
	events = { AllowedGearTypeChanged = "d", ClientMemoryPressureChanged = "", GraphicsQualityChangeRequest = "", ItemChanged = "d", Loaded = "", ScreenshotReady = "s", ScreenshotSavedToAlbum = "s", ServerLifecycleChanged = "", ServerLowMemoryWarning = "", ServerRestartScheduled = "", UniverseMetadataLoaded = "s" },
	props = { CreatorId = "number|nr", CreatorType = "#CreatorType|nr", Environment = "string|swnr", GameId = "number|nr", GearGenreSetting = "#GearGenreSetting|ndr", Genre = "#Genre|nr", IsPioneerBuild = "boolean|swndr", IsSFFlagsLoaded = "boolean|swnr", JobId = "string|nr", MatchmakingType = "#MatchmakingType|nr", PioneerSource = "#PioneerSource|swndr", PlaceId = "number|nr", PlaceVersion = "number|nr", PrivateServerId = "string|nr", PrivateServerOwnerId = "number|nr", RunService = "@RunService|nr", ServerRegion = "string|nr", VIPServerId = "string|ndr", VIPServerOwnerId = "number|ndr", Workspace = "@Workspace|nr", lighting = "@Instance|ndr", workspace = "@Workspace|ndr" },
	defaults = { ClassName = "DataModel", Name = "DataModel" },
}
classes.DataModelMesh = {
	base = "Instance", create = false, service = false,
	props = { Offset = "Vector3|", Scale = "Vector3|", VertexColor = "Vector3|" },
	defaults = { ClassName = "DataModelMesh", Name = "DataModelMesh" },
}
classes.DataStore = {
	base = "GlobalDataStore", create = false, service = false,
	methods = { GetVersionAsync = "string,string|y", GetVersionAtTimeAsync = "string,number|y", ListKeysAsync = "string?,number?,string?,boolean?|y", ListVersionsAsync = "string,#SortDirection?,number?,number?,number?|y", RemoveVersionAsync = "string,string|yd" },
	defaults = { ClassName = "DataStore", Name = "DataStore" },
}
classes.DataStoreIncrementOptions = {
	base = "Instance", create = true, service = false,
	methods = { GetMetadata = "|", SetMetadata = "Dictionary|" },
	defaults = { ClassName = "DataStoreIncrementOptions", Name = "DataStoreIncrementOptions" },
}
classes.DataStoreKeyInfo = {
	base = "Instance", create = false, service = false,
	methods = { GetMetadata = "|", GetUserIds = "|" },
	props = { CreatedTime = "number|nr", UpdatedTime = "number|nr", Version = "string|nr" },
	defaults = { ClassName = "DataStoreKeyInfo", Name = "DataStoreKeyInfo" },
}
classes.DataStoreOptions = {
	base = "Instance", create = true, service = false,
	methods = { SetExperimentalFeatures = "Dictionary|" },
	props = { AllScopes = "boolean|" },
	defaults = { ClassName = "DataStoreOptions", Name = "DataStoreOptions" },
}
classes.DataStoreService = {
	base = "Instance", create = false, service = true,
	methods = { GetDataStore = "string,string?,@Instance?|", GetGlobalDataStore = "|", GetOrderedDataStore = "string,string?|", GetRequestBudgetForRequestType = "#DataStoreRequestType|", ListDataStoresAsync = "string?,number?,string?|y", SetRateLimitForRequestType = "#DataStoreRequestType,number,number|" },
	props = { AutomaticRetry = "boolean|swn", LegacyNamingScheme = "boolean|swd" },
	defaults = { AutomaticRetry = "true", ClassName = "DataStoreService", LegacyNamingScheme = "false", Name = "DataStoreService", Sandboxed = "false", SourceAssetId = "-1" },
}
classes.DataStoreSetOptions = {
	base = "Instance", create = true, service = false,
	methods = { GetMetadata = "|", SetMetadata = "Dictionary|" },
	defaults = { ClassName = "DataStoreSetOptions", Name = "DataStoreSetOptions" },
}
classes.Debris = {
	base = "Instance", create = false, service = true,
	methods = { AddItem = "@Instance,number?|", SetLegacyMaxItems = "boolean|s", addItem = "@Instance,number?|d" },
	props = { MaxItems = "number|d" },
	defaults = { ClassName = "Debris", MaxItems = "1000", Name = "Debris", Sandboxed = "false", SourceAssetId = "-1" },
}
classes.Decal = {
	base = "FaceInstance", create = true, service = false,
	props = { AutoLocalize = "boolean|", Color3 = "Color3|", ColorMap = "ContentId|n", ColorMapContent = "Content|n", EmissiveMaskContent = "Content|", EmissiveStrength = "number|", EmissiveTint = "Color3|", LocalTransparencyModifier = "number|n", LocalizedTextureContent = "Content|swn", MetalnessMap = "ContentId|", MetalnessMapContent = "Content|", NormalMap = "ContentId|", NormalMapContent = "Content|", ResampleMode = "#ResamplerMode|", Rotation = "number|", RoughnessMap = "ContentId|", RoughnessMapContent = "Content|", Shiny = "number|nd", Specular = "number|nd", Texture = "ContentId|", TextureContent = "Content|", TexturePack = "ContentId|sw", TexturePackContent = "Content|sw", Transparency = "number|", UVOffset = "Vector2|", UVScale = "Vector2|", ZIndex = "number|" },
	defaults = { ClassName = "Decal", Color3 = "1,1,1", Face = "Front", Name = "Decal", Sandboxed = "false", SourceAssetId = "-1", TexturePack = "", Transparency = "0", UVOffset = "0,0", UVScale = "1,1", ZIndex = "1" },
}
classes.DepthOfFieldEffect = {
	base = "PostEffect", create = true, service = false,
	props = { FarIntensity = "number|", FocusDistance = "number|", InFocusRadius = "number|", NearIntensity = "number|" },
	defaults = { ClassName = "DepthOfFieldEffect", Enabled = "true", FarIntensity = "0.75", FocusDistance = "0.05", InFocusRadius = "10", Name = "DepthOfFieldEffect", NearIntensity = "0.75", Sandboxed = "false", SourceAssetId = "-1" },
}
classes.Dialog = {
	base = "Instance", create = true, service = false,
	methods = { GetCurrentPlayers = "|", SetGuiObject = "@BillboardGui|s", SetPlayerIsUsing = "@Instance,boolean|s", SignalDialogChoiceSelected = "@Instance,@Instance|s" },
	events = { DialogChoiceSelected = "" },
	props = { BehaviorType = "#DialogBehaviorType|", ConversationDistance = "number|", GoodbyeChoiceActive = "boolean|", GoodbyeDialog = "string|", InUse = "boolean|", InitialPrompt = "string|", Purpose = "#DialogPurpose|", Tone = "#DialogTone|", TriggerDistance = "number|", TriggerOffset = "Vector3|" },
	defaults = { BehaviorType = "SinglePlayer", ClassName = "Dialog", ConversationDistance = "25", GoodbyeChoiceActive = "true", GoodbyeDialog = "", InitialPrompt = "", Name = "Dialog", Purpose = "Help", Sandboxed = "false", SourceAssetId = "-1", Tone = "Neutral", TriggerDistance = "0", TriggerOffset = "0,0,0" },
}
classes.EqualizerSoundEffect = {
	base = "SoundEffect", create = true, service = false,
	props = { HighGain = "number|", LowGain = "number|", MidGain = "number|" },
	defaults = { ClassName = "EqualizerSoundEffect", Enabled = "true", HighGain = "0", LowGain = "-20", MidGain = "-10", Name = "EqualizerSoundEffect", Priority = "0", Sandboxed = "false", SourceAssetId = "-1" },
}
classes.Explosion = {
	base = "Instance", create = true, service = false,
	events = { Hit = "" },
	props = { BlastPressure = "number|", BlastRadius = "number|", DestroyJointRadiusPercent = "number|", ExplosionType = "#ExplosionType|", LocalTransparencyModifier = "number|n", Position = "Vector3|", TimeScale = "number|", Visible = "boolean|" },
	defaults = { BlastPressure = "500000", BlastRadius = "4", ClassName = "Explosion", DestroyJointRadiusPercent = "1", ExplosionType = "Craters", Name = "Explosion", Position = "0,0,0", Sandboxed = "false", SourceAssetId = "-1", TimeScale = "1", Visible = "true" },
}
classes.FaceInstance = {
	base = "Instance", create = false, service = false,
	props = { Face = "#NormalId|" },
	defaults = { ClassName = "FaceInstance", Name = "FaceInstance" },
}
classes.FileMesh = {
	base = "DataModelMesh", create = true, service = false,
	props = { MeshContent = "Content|", MeshId = "ContentId|", TextureContent = "Content|", TextureId = "ContentId|" },
	defaults = { ClassName = "FileMesh", MeshId = "", Name = "FileMesh", Offset = "0,0,0", Sandboxed = "false", Scale = "1,1,1", SourceAssetId = "-1", TextureId = "", VertexColor = "1,1,1" },
}
classes.Fire = {
	base = "Instance", create = true, service = false,
	methods = { FastForward = "number|s" },
	props = { Color = "Color3|", Enabled = "boolean|", Heat = "number|n", LocalTransparencyModifier = "number|n", SecondaryColor = "Color3|", Size = "number|n", TimeScale = "number|", size = "number|nd" },
	defaults = { ClassName = "Fire", Color = "0.92549,0.545098,0.27451", Enabled = "true", Heat = "9", Name = "Fire", Sandboxed = "false", SecondaryColor = "0.545098,0.313726,0.215686", Size = "5", SourceAssetId = "-1", TimeScale = "1" },
}
classes.FloorWire = {
	base = "GuiBase3d", create = true, service = false,
	props = { CycleOffset = "number|", From = "@BasePart|", StudsBetweenTextures = "number|", Texture = "ContentId|", TextureSize = "Vector2|", To = "@BasePart|", Velocity = "number|", WireRadius = "number|" },
	defaults = { ClassName = "FloorWire", Color3 = "0.0509804,0.411765,0.67451", CycleOffset = "0", Name = "FloorWire", Sandboxed = "false", SourceAssetId = "-1", StudsBetweenTextures = "4", Texture = "", TextureSize = "1,1", Transparency = "0", Velocity = "2", Visible = "true", WireRadius = "0.0625" },
}
classes.Folder = {
	base = "Instance", create = true, service = false,
	props = { ExplorerIconContent = "Content|", IconTint = "Color3|" },
	defaults = { ClassName = "Folder", Name = "Folder", Sandboxed = "false", SourceAssetId = "-1" },
}
classes.ForceField = {
	base = "Instance", create = true, service = false,
	props = { Visible = "boolean|" },
	defaults = { ClassName = "ForceField", Name = "ForceField", Sandboxed = "false", SourceAssetId = "-1", Visible = "true" },
}
classes.FormFactorPart = {
	base = "BasePart", create = false, service = false,
	props = { FormFactor = "#FormFactor|nd", formFactor = "#FormFactor|nd" },
	defaults = { ClassName = "FormFactorPart", Name = "FormFactorPart" },
}
classes.Frame = {
	base = "GuiObject", create = true, service = false,
	props = { Style = "#FrameStyle|" },
	defaults = { Active = "false", AnchorPoint = "0,0", AutoLocalize = "true", AutomaticSize = "None", BackgroundColor3 = "0.639216,0.635294,0.647059", BackgroundTransparency = "0", BorderColor3 = "0.105882,0.164706,0.207843", BorderMode = "Outline", BorderSizePixel = "1", ClassName = "Frame", ClipsDescendants = "false", Draggable = "false", Interactable = "true", LayoutOrder = "0", Name = "Frame", Position = "0,0,0,0", Rotation = "0", Sandboxed = "false", Selectable = "false", SelectionBehaviorDown = "Escape", SelectionBehaviorLeft = "Escape", SelectionBehaviorRight = "Escape", SelectionBehaviorUp = "Escape", SelectionGroup = "false", SelectionOrder = "0", Size = "0,0,0,0", SizeConstraint = "RelativeXY", SourceAssetId = "-1", Style = "Custom", Visible = "true", ZIndex = "1" },
}
classes.GlobalDataStore = {
	base = "Instance", create = false, service = false,
	methods = { BatchGetAsync = "Array,Dictionary?|y", GetAsync = "string,@DataStoreGetOptions?|y", IncrementAsync = "string,number?,Array?,@DataStoreIncrementOptions?|y", OnUpdate = "string,Function|d", RemoveAsync = "string|y", SetAsync = "string,Variant,Array?,@DataStoreSetOptions?|y", UpdateAsync = "string,Function|y" },
	defaults = { ClassName = "GlobalDataStore", Name = "GlobalDataStore" },
}
classes.Glue = {
	base = "JointInstance", create = true, service = false,
	props = { F0 = "Vector3|", F1 = "Vector3|", F2 = "Vector3|", F3 = "Vector3|" },
	defaults = { C0 = "0,0,0,1,0,0,0,1,0,0,0,1", C1 = "0,0,0,1,0,0,0,1,0,0,0,1", ClassName = "Glue", Enabled = "true", F0 = "0,0,0", F1 = "0,0,0", F2 = "0,0,0", F3 = "0,0,0", Name = "Glue", Sandboxed = "false", SourceAssetId = "-1" },
}
classes.GuiBase = {
	base = "Instance", create = false, service = false,
	defaults = { ClassName = "GuiBase", Name = "GuiBase" },
}
classes.GuiBase2d = {
	base = "GuiBase", create = false, service = false,
	events = { SelectionChanged = "" },
	props = { AbsolutePosition = "Vector2|nr", AbsoluteRotation = "number|nr", AbsoluteSize = "Vector2|nr", AutoLocalize = "boolean|", ClippedRect = "Rect|swnr", IsNotOccluded = "boolean|swnr", Localize = "boolean|nd", RawRect2D = "Rect|swnr", RootLocalizationTable = "@LocalizationTable|", SelectionBehaviorDown = "#SelectionBehavior|", SelectionBehaviorLeft = "#SelectionBehavior|", SelectionBehaviorRight = "#SelectionBehavior|", SelectionBehaviorUp = "#SelectionBehavior|", SelectionGroup = "boolean|", TotalGroupScale = "number|swnr" },
	defaults = { ClassName = "GuiBase2d", Name = "GuiBase2d" },
}
classes.GuiBase3d = {
	base = "GuiBase", create = false, service = false,
	props = { Color = "BrickColor|nd", Color3 = "Color3|", Transparency = "number|", Visible = "boolean|" },
	defaults = { ClassName = "GuiBase3d", Name = "GuiBase3d" },
}
classes.GuiButton = {
	base = "GuiObject", create = false, service = false,
	events = { Activated = "", MouseButton1Click = "", MouseButton1Down = "", MouseButton1Up = "", MouseButton2Click = "", MouseButton2Down = "", MouseButton2Up = "", SecondaryActivated = "" },
	props = { AutoButtonColor = "boolean|", HoverHapticEffect = "@HapticEffect|", Modal = "boolean|", PressHapticEffect = "@HapticEffect|", Selected = "boolean|", Style = "#ButtonStyle|" },
	defaults = { ClassName = "GuiButton", Name = "GuiButton" },
}
classes.GuiLabel = {
	base = "GuiObject", create = false, service = false,
	defaults = { ClassName = "GuiLabel", Name = "GuiLabel" },
}
classes.GuiObject = {
	base = "GuiBase2d", create = false, service = false,
	methods = { TweenPosition = "UDim2,#EasingDirection?,#EasingStyle?,number?,boolean?,Function?|d", TweenPositionInternal = "UDim2,#EasingDirection?,#EasingStyle?,number?,boolean?,Function?|s", TweenSize = "UDim2,#EasingDirection?,#EasingStyle?,number?,boolean?,Function?|d", TweenSizeAndPosition = "UDim2,UDim2,#EasingDirection?,#EasingStyle?,number?,boolean?,Function?|d", TweenSizeAndPositionInternal = "UDim2,UDim2,#EasingDirection?,#EasingStyle?,number?,boolean?,Function?|s", TweenSizeInternal = "UDim2,#EasingDirection?,#EasingStyle?,number?,boolean?,Function?|s" },
	events = { DragBegin = "d", DragStopped = "d", InputBegan = "", InputChanged = "", InputEnded = "", MouseEnter = "", MouseLeave = "", MouseMoved = "", MouseWheelBackward = "", MouseWheelForward = "", SelectionGained = "", SelectionLost = "", TouchLongPress = "", TouchPan = "", TouchPinch = "", TouchRotate = "", TouchSwipe = "", TouchTap = "" },
	props = { Active = "boolean|", AnchorPoint = "Vector2|", AutomaticSize = "#AutomaticSize|", BackgroundColor = "BrickColor|nd", BackgroundColor3 = "Color3|", BackgroundTransparency = "number|", BorderColor = "BrickColor|nd", BorderColor3 = "Color3|", BorderMode = "#BorderMode|", BorderSizePixel = "number|", ClipsDescendants = "boolean|", Draggable = "boolean|d", GuiState = "#GuiState|nr", InputSink = "#InputSink|n", Interactable = "boolean|", LayoutOrder = "number|", NextSelectionDown = "@GuiObject|", NextSelectionLeft = "@GuiObject|", NextSelectionRight = "@GuiObject|", NextSelectionUp = "@GuiObject|", Position = "UDim2|", Rotation = "number|", Selectable = "boolean|", SelectionImageObject = "@GuiObject|", SelectionOrder = "number|", SelectionRect2D = "Rect|swnr", Size = "UDim2|", SizeConstraint = "#SizeConstraint|", Transparency = "number|nd", Visible = "boolean|", ZIndex = "number|" },
	defaults = { ClassName = "GuiObject", Name = "GuiObject" },
}
classes.GuiService = {
	base = "Instance", create = false, service = true,
	callbacks = { SendCoreUiNotification = "s" },
	methods = { AddCenterDialog = "@Instance,#CenterDialogType,Function,Function|s", AddKey = "string|s", AddSelectionParent = "string,@Instance|d", AddSelectionTuple = "string,Tuple|d", AddSpecialKey = "#SpecialKey|s", BroadcastNotification = "string,number|s", ClearError = "|s", CloseInspectMenu = "|", CloseStatsBasedOnInputString = "string|s", DismissNotification = "string|", ForceTenFootInterface = "boolean|s", GetAutoUIScaleHundredths = "|s", GetBrickCount = "|s", GetClosestDialogToPosition = "Vector3|s", GetClosestVisibleDialogToPosition = "Vector3|s", GetEffectiveUIScaleHundredths = "|s", GetEmotesMenuOpen = "|", GetErrorCode = "|s", GetErrorDetails = "|s", GetErrorMessage = "|sd", GetErrorType = "|s", GetGameplayPausedNotificationEnabled = "|", GetGuiInset = "|", GetGuiIsVisible = "#GuiType|s", GetHardwareSafeViewport = "|s", GetInsetArea = "#ScreenInsets|", GetInspectMenuEnabled = "|", GetNotificationTypeList = "|s", GetRawScreenScale = "|s", GetResolutionScale = "|s", GetSafeZoneOffsets = "|s", GetScreenResolution = "|sy", GetUIScaleOptions = "|s", GetUiMessage = "|s", InspectPlayerFromHumanoidDescription = "@Instance,string|", InspectPlayerFromUserId = "number|", InspectPlayerFromUserIdWithCtx = "number,string|s", IsMemoryTrackerEnabled = "|s", IsTenFootInterface = "|", OnNotificationDisplayed = "string|s", OnNotificationInteraction = "string,number|s", OpenBrowserWindow = "string|sd", OpenNativeOverlay = "string,string|sd", RemoveCenterDialog = "@Instance|s", RemoveKey = "string|s", RemoveSelectionGroup = "string|d", RemoveSpecialKey = "#SpecialKey|s", Select = "@Instance|", SendNotification = "Dictionary|", SendUIOcclusionMetricsForQueryRegion = "UDim2,UDim2,string|s", SetEmotesMenuOpen = "boolean|", SetGameplayPausedNotificationEnabled = "boolean|", SetGlobalGuiInset = "number,number,number,number|s", SetHardwareSafeAreaInsets = "number,number,number,number|s", SetInspectMenuEnabled = "boolean|", SetMenuIsOpen = "boolean,string?|s", SetPurchasePromptIsShown = "boolean|s", SetSafeZoneOffsets = "number,number,number,number|s", SetTopbarInset = "Rect|s", SetUIScaleMultiplier = "number|s", SetUiMessage = "#UiMessageType,string?|s", ShowStatsBasedOnInputString = "string|s", ToggleFullscreen = "|s", ToggleGuiIsVisibleForCaptures = "#GuiType|s", ToggleGuiIsVisibleIfAllowed = "#GuiType|s" },
	events = { BrowserWindowClosed = "sd", CloseInspectMenuRequest = "s", CoreGuiRenderOverflowed = "s", EmotesMenuOpenChanged = "s", ErrorMessageChanged = "sd", GuiVisibilityChangedSignal = "s", InspectMenuEnabledChangedSignal = "s", InspectPlayerFromHumanoidDescriptionRequest = "s", InspectPlayerFromUserIdWithCtxRequest = "s", KeyPressed = "s", MenuClosed = "", MenuOpened = "", NativeClose = "s", NetworkPausedEnabledChanged = "s", Open9SliceEditor = "s", OpenStyleEditor = "s", PurchasePromptShown = "s", SafeZoneOffsetsChanged = "s", ScrollStateChanged = "s", ShowLeaveConfirmation = "s", SpecialKeyPressed = "s", UiMessageChanged = "s" },
	props = { AutoSelectGuiEnabled = "boolean|", CoreEffectFolder = "@Folder|swn", CoreGuiFolder = "@Folder|swn", CoreGuiNavigationEnabled = "boolean|n", DisplayScalingMode = "#DisplayScalingMode|sw", GuiNavigationEnabled = "boolean|", IsModalDialog = "boolean|ndr", IsWindows = "boolean|ndr", MenuIsOpen = "boolean|nr", PreferredTextSize = "#PreferredTextSize|nr", PreferredTransparency = "number|nr", ReducedMotionEnabled = "boolean|nr", SelectedCoreObject = "@GuiObject|swn", SelectedObject = "@GuiObject|", TopbarInset = "Rect|nr", TouchControlsEnabled = "boolean|", ViewportDisplaySize = "#DisplaySize|nr", ViewportSizeInMM = "Vector2|swnr" },
	defaults = { ClassName = "GuiService", Name = "GuiService" },
}
classes.HandleAdornment = {
	base = "PVAdornment", create = false, service = false,
	events = { MouseButton1Down = "", MouseButton1Up = "", MouseEnter = "", MouseLeave = "" },
	props = { AdornCullingMode = "#AdornCullingMode|", AlwaysOnTop = "boolean|", CFrame = "CFrame|", GizmoReference = "@Instance|swn", SizeRelativeOffset = "Vector3|", ZIndex = "number|" },
	defaults = { ClassName = "HandleAdornment", Name = "HandleAdornment" },
}
classes.HandlesBase = {
	base = "PartAdornment", create = false, service = false,
	defaults = { ClassName = "HandlesBase", Name = "HandlesBase" },
}
classes.HapticService = {
	base = "Instance", create = false, service = true,
	methods = { GetMotor = "#UserInputType,#VibrationMotor|", IsMotorSupported = "#UserInputType,#VibrationMotor|", IsVibrationSupported = "#UserInputType|", SetMotor = "#UserInputType,#VibrationMotor,Tuple|" },
	defaults = { ClassName = "HapticService", Name = "HapticService" },
}
classes.Highlight = {
	base = "Instance", create = true, service = false,
	props = { Adornee = "@Instance|", DepthMode = "#HighlightDepthMode|", Enabled = "boolean|", FillColor = "Color3|", FillTransparency = "number|", LineThickness = "number|sw", OutlineColor = "Color3|", OutlineTransparency = "number|", ReservedId = "#ReservedHighlightId|sw" },
	defaults = { ClassName = "Highlight", DepthMode = "AlwaysOnTop", Enabled = "true", FillColor = "1,0,0", FillTransparency = "0.5", Name = "Highlight", OutlineColor = "1,1,1", OutlineTransparency = "0", Sandboxed = "false", SourceAssetId = "-1" },
}
classes.HingeConstraint = {
	base = "Constraint", create = true, service = false,
	props = { ActuatorType = "#ActuatorType|", AngularResponsiveness = "number|", AngularSpeed = "number|", AngularVelocity = "number|", CurrentAngle = "number|nr", LimitsEnabled = "boolean|", LowerAngle = "number|", MotorMaxAcceleration = "number|", MotorMaxTorque = "number|", Radius = "number|", Restitution = "number|", ServoMaxTorque = "number|", SoftlockServoUponReachingTarget = "boolean|d", TargetAngle = "number|", UpperAngle = "number|" },
	defaults = { ActuatorType = "None", AngularResponsiveness = "45", AngularSpeed = "0", AngularVelocity = "0", ClassName = "HingeConstraint", Color = "1009", Enabled = "true", LimitsEnabled = "false", LowerAngle = "-45", MotorMaxAcceleration = "500000", MotorMaxTorque = "0", Name = "HingeConstraint", Radius = "0.15", Restitution = "0", Sandboxed = "false", ServoMaxTorque = "0", SoftlockServoUponReachingTarget = "false", SourceAssetId = "-1", TargetAngle = "0", UpperAngle = "45", Visible = "false" },
}
classes.HopperBin = {
	base = "BackpackItem", create = true, service = false,
	methods = { Disable = "|s", ToggleSelect = "|s" },
	events = { Deselected = "", Selected = "" },
	props = { Active = "boolean|", BinType = "#BinType|" },
	defaults = { Active = "false", BinType = "Script", ClassName = "HopperBin", Name = "HopperBin" },
}
classes.HttpService = {
	base = "Instance", create = false, service = true,
	methods = { CreateWebStreamClient = "#WebStreamClientType,Dictionary|", CreateWebStreamClientInternal = "#WebStreamClientType,Dictionary|s", GenerateGUID = "boolean?|", GetAsync = "Variant,boolean?,Variant|y", GetHttpEnabled = "|s", GetSecret = "string|", GetUserAgent = "|s", JSONDecode = "string|", JSONDecodeAsync = "string|sy", JSONEncode = "Variant|", JSONEncodeAsync = "Variant|sy", PostAsync = "Variant,string,#HttpContentType?,boolean?,Variant|y", RequestAccessTokenScopesAsync = "Array|y", RequestAsync = "Dictionary|y", RequestInternal = "Dictionary|s", SetHttpEnabled = "boolean|s", UrlEncode = "string|" },
	props = { HttpEnabled = "boolean|w" },
	defaults = { ClassName = "HttpService", HttpEnabled = "false", Name = "HttpService", Sandboxed = "false", SourceAssetId = "-1" },
}
classes.Humanoid = {
	base = "Instance", create = true, service = false,
	methods = { AddAccessory = "@Instance|", AddCustomStatus = "string|d", AddStatus = "#Status?|d", ApplyAvatarRules = "Variant|syd", ApplyAvatarRulesAsync = "Variant|y", ApplyDescription = "@HumanoidDescription,#AssetTypeVerification?|yd", ApplyDescriptionAsync = "@HumanoidDescription,#AssetTypeVerification?|y", ApplyDescriptionReset = "@HumanoidDescription,#AssetTypeVerification?|yd", ApplyDescriptionResetAsync = "@HumanoidDescription,#AssetTypeVerification?|y", BuildRigFromAttachments = "|", CacheDefaults = "|s", ChangeState = "#HumanoidStateType?|", ComputeOriginalSizeForPart = "@Instance|s", ComputeR15BodyBoundingBox = "|s", EquipTool = "@Instance|", GetAccessories = "|", GetAccessoryHandleScale = "@Instance,#BodyPartR15|s", GetAppliedDescription = "|", GetBodyPartR15 = "@Instance|", GetCanCollideOnDeath = "@BasePart,boolean|", GetLimb = "@Instance|", GetMoveVelocity = "|", GetPlayingAnimationTracks = "|d", GetRelativeVelocityAtFloor = "|", GetState = "|", GetStateEnabled = "#HumanoidStateType|", GetStatuses = "|d", HasCustomStatus = "string|d", HasStatus = "#Status?|d", LoadAnimation = "@Animation|d", Move = "Vector3,boolean?|", MoveTo = "Vector3,@Instance?|", PlayAvatarEffectAsync = "number|sy", PlayEmote = "string|yd", PlayEmoteAndGetAnimTrackById = "number|sy", PlayEmoteAsync = "string|y", RemoveAccessories = "|", RemoveCustomStatus = "string|d", RemoveStatus = "#Status?|d", ReplaceBodyPartR15 = "#BodyPartR15,@BasePart|", SetClickToWalkEnabled = "boolean|s", SetStateEnabled = "#HumanoidStateType,boolean|", TakeDamage = "number|", UnequipTools = "|", loadAnimation = "@Animation|d", takeDamage = "number|d" },
	events = { AnimationPlayed = "d", ApplyDescriptionFinished = "", Climbing = "", ClusterCompositionFinished = "s", CustomStatusAdded = "d", CustomStatusRemoved = "d", Died = "", EmoteTriggered = "s", FallingDown = "", FreeFalling = "", GettingUp = "", HealthChanged = "", Jumping = "", MoveToFinished = "", PlatformStanding = "", Ragdoll = "", Running = "", Seated = "", StateChanged = "", StateEnabledChanged = "", StatusAdded = "d", StatusRemoved = "d", Strafing = "", Swimming = "", Touched = "" },
	props = { AutoJumpEnabled = "boolean|", AutoRotate = "boolean|", AutomaticScalingEnabled = "boolean|", BreakJointsOnDeath = "boolean|", CameraOffset = "Vector3|", CollisionType = "#HumanoidCollisionType|wd", DisplayDistanceType = "#HumanoidDisplayDistanceType|", DisplayName = "string|", EvaluateStateMachine = "boolean|", FloorMaterial = "#Material|nr", Health = "number|n", HealthDisplayDistance = "number|", HealthDisplayType = "#HumanoidHealthDisplayType|", HipHeight = "number|", InternalDisplayName = "string|swn", Jump = "boolean|n", JumpHeight = "number|", JumpPower = "number|", LeftLeg = "@BasePart|nd", MaxHealth = "number|", MaxSlopeAngle = "number|", MoveDirection = "Vector3|nr", NameDisplayDistance = "number|", NameOcclusion = "#NameOcclusion|", PlatformStand = "boolean|", RequiresNeck = "boolean|", RigType = "#HumanoidRigType|", RightLeg = "@BasePart|nd", RootPart = "@BasePart|nr", SeatPart = "@BasePart|nr", Sit = "boolean|", TargetPoint = "Vector3|", Torso = "@BasePart|nd", UseJumpPower = "boolean|", UsesAvatarCollider = "boolean|w", WalkSpeed = "number|", WalkToPart = "@BasePart|", WalkToPoint = "Vector3|", maxHealth = "number|nd" },
	defaults = { AutoJumpEnabled = "true", AutoRotate = "true", AutomaticScalingEnabled = "true", BreakJointsOnDeath = "true", ClassName = "Humanoid", CollisionType = "OuterBox", DisplayDistanceType = "Viewer", DisplayName = "", EvaluateStateMachine = "true", HealthDisplayDistance = "100", HealthDisplayType = "DisplayWhenDamaged", HipHeight = "0", JumpHeight = "7.2", JumpPower = "50", MaxHealth = "100", MaxSlopeAngle = "89", Name = "Humanoid", NameDisplayDistance = "100", NameOcclusion = "OccludeAll", RequiresNeck = "true", RigType = "R6", Sandboxed = "false", SourceAssetId = "-1", UseJumpPower = "true", WalkSpeed = "16" },
}
classes.HumanoidDescription = {
	base = "Instance", create = true, service = false,
	methods = { AddEmote = "string,number|", GetAccessories = "boolean|", GetEmotes = "|", GetEquippedEmotes = "|", RemoveEmote = "string|", SetAccessories = "Array,boolean|", SetEmotes = "Dictionary|", SetEquippedEmotes = "Array|" },
	events = { EmotesChanged = "", EquippedEmotesChanged = "" },
	props = { AccessoryBlob = "string|nx", BackAccessory = "string|n", BodyTypeScale = "number|", ClimbAnimation = "number|", DepthScale = "number|", Face = "number|", FaceAccessory = "string|n", FallAnimation = "number|", FrontAccessory = "string|n", GraphicTShirt = "number|", HairAccessory = "string|n", HatAccessory = "string|n", Head = "number|n", HeadColor = "Color3|n", HeadScale = "number|", HeightScale = "number|", IdleAnimation = "number|", JumpAnimation = "number|", LeftArm = "number|n", LeftArmColor = "Color3|n", LeftLeg = "number|n", LeftLegColor = "Color3|n", MoodAnimation = "number|", NeckAccessory = "string|n", NumberEmotesLoaded = "number|sw", Pants = "number|", ProportionScale = "number|", ResetIncludesBodyParts = "boolean|sw", RightArm = "number|n", RightArmColor = "Color3|n", RightLeg = "number|n", RightLegColor = "Color3|n", RunAnimation = "number|", Shirt = "number|", ShouldersAccessory = "string|n", StaticFacialAnimation = "boolean|", SwimAnimation = "number|", Torso = "number|n", TorsoColor = "Color3|n", UseAvatarSettings = "boolean|", WaistAccessory = "string|n", WalkAnimation = "number|", WidthScale = "number|" },
	defaults = { BodyTypeScale = "0.3", ClassName = "HumanoidDescription", ClimbAnimation = "0", DepthScale = "1", Face = "0", FallAnimation = "0", GraphicTShirt = "0", HeadScale = "1", HeightScale = "1", IdleAnimation = "0", JumpAnimation = "0", MoodAnimation = "0", Name = "HumanoidDescription", Pants = "0", ProportionScale = "1", RunAnimation = "0", Sandboxed = "false", Shirt = "0", SourceAssetId = "-1", SwimAnimation = "0", WalkAnimation = "0", WidthScale = "1" },
}
classes.ImageButton = {
	base = "GuiButton", create = true, service = false,
	methods = { SetEnableContentImageSizeChangedEvents = "boolean|s" },
	props = { ContentImageSize = "Vector2|swnr", HoverImage = "ContentId|", HoverImageContent = "Content|", Image = "ContentId|", ImageColor3 = "Color3|", ImageContent = "Content|", ImageRectOffset = "Vector2|", ImageRectSize = "Vector2|", ImageTransparency = "number|", IsLoaded = "boolean|nr", LocalizedImageContent = "Content|swn", PressedImage = "ContentId|", PressedImageContent = "Content|", ResampleMode = "#ResamplerMode|", ScaleType = "#ScaleType|", SliceCenter = "Rect|", SliceScale = "number|", TileSize = "UDim2|" },
	defaults = { Active = "true", AnchorPoint = "0,0", AutoButtonColor = "true", AutoLocalize = "true", AutomaticSize = "None", BackgroundColor3 = "0.639216,0.635294,0.647059", BackgroundTransparency = "0", BorderColor3 = "0.105882,0.164706,0.207843", BorderMode = "Outline", BorderSizePixel = "1", ClassName = "ImageButton", ClipsDescendants = "false", Draggable = "false", ImageColor3 = "1,1,1", ImageRectOffset = "0,0", ImageRectSize = "0,0", ImageTransparency = "0", Interactable = "true", LayoutOrder = "0", Modal = "false", Name = "ImageButton", Position = "0,0,0,0", ResampleMode = "Default", Rotation = "0", Sandboxed = "false", ScaleType = "Stretch", Selectable = "true", Selected = "false", SelectionBehaviorDown = "Escape", SelectionBehaviorLeft = "Escape", SelectionBehaviorRight = "Escape", SelectionBehaviorUp = "Escape", SelectionGroup = "false", SelectionOrder = "0", Size = "0,0,0,0", SizeConstraint = "RelativeXY", SliceCenter = "0,0,0,0", SliceScale = "1", SourceAssetId = "-1", Style = "Custom", TileSize = "1,0,1,0", Visible = "true", ZIndex = "1" },
}
classes.ImageLabel = {
	base = "GuiLabel", create = true, service = false,
	methods = { SetEnableContentImageSizeChangedEvents = "boolean|s" },
	props = { ContentImageSize = "Vector2|swnr", Image = "ContentId|", ImageColor3 = "Color3|", ImageContent = "Content|", ImageRectOffset = "Vector2|", ImageRectSize = "Vector2|", ImageTransparency = "number|", IsLoaded = "boolean|nr", LocalizedImageContent = "Content|swn", ResampleMode = "#ResamplerMode|", ScaleType = "#ScaleType|", SliceCenter = "Rect|", SliceScale = "number|", TileSize = "UDim2|" },
	defaults = { Active = "false", AnchorPoint = "0,0", AutoLocalize = "true", AutomaticSize = "None", BackgroundColor3 = "0.639216,0.635294,0.647059", BackgroundTransparency = "0", BorderColor3 = "0.105882,0.164706,0.207843", BorderMode = "Outline", BorderSizePixel = "1", ClassName = "ImageLabel", ClipsDescendants = "false", Draggable = "false", ImageColor3 = "1,1,1", ImageRectOffset = "0,0", ImageRectSize = "0,0", ImageTransparency = "0", Interactable = "true", LayoutOrder = "0", Name = "ImageLabel", Position = "0,0,0,0", ResampleMode = "Default", Rotation = "0", Sandboxed = "false", ScaleType = "Stretch", Selectable = "false", SelectionBehaviorDown = "Escape", SelectionBehaviorLeft = "Escape", SelectionBehaviorRight = "Escape", SelectionBehaviorUp = "Escape", SelectionGroup = "false", SelectionOrder = "0", Size = "0,0,0,0", SizeConstraint = "RelativeXY", SliceCenter = "0,0,0,0", SliceScale = "1", SourceAssetId = "-1", TileSize = "1,0,1,0", Visible = "true", ZIndex = "1" },
}
classes.InputAction = {
	base = "Instance", create = true, service = false,
	methods = { Fire = "Variant|d", GetInputBindings = "|s", GetPreferredBindingList = "number?|s", GetState = "|" },
	events = { InputBindingsChanged = "s", Pressed = "", Released = "", StateChanged = "" },
	props = { BoolState = "boolean|swnrx", Direction1DState = "number|swnrx", Direction2DState = "Vector2|swnrx", Direction3DState = "Vector3|swnrx", DisplayName = "string|", Editor = "boolean|swnx", Enabled = "boolean|", PreferredBinding = "@InputBinding|nr", Type = "#InputActionType|", ViewportPositionState = "Vector2|swnrx" },
	defaults = { ClassName = "InputAction", Enabled = "true", Name = "InputAction", Sandboxed = "false", SourceAssetId = "-1", Type = "Bool" },
}
classes.InputBinding = {
	base = "Instance", create = true, service = false,
	methods = { Fire = "Variant|", Recalibrate = "|" },
	props = { Backward = "#KeyCode|", ClampMagnitudeToOne = "boolean|", Deadzone = "NumberRange|", DisplayImage = "Content|", DisplayName = "string|", Down = "#KeyCode|", Editor = "boolean|swnx", Forward = "#KeyCode|", KeyCode = "#KeyCode|", Left = "#KeyCode|", PointerIndex = "number|", PressedThreshold = "number|", PrimaryModifier = "#KeyCode|", ReleasedThreshold = "number|", ResponseCurve = "number|", Right = "#KeyCode|", Scale = "number|", SecondaryModifier = "#KeyCode|", Type = "#InputBindingType|", UIButton = "@GuiButton|", UIModifier = "@GuiButton|", Up = "#KeyCode|", Vector2Scale = "Vector2|", Vector3Scale = "Vector3|" },
	defaults = { Backward = "Unknown", ClassName = "InputBinding", Down = "Unknown", Forward = "Unknown", KeyCode = "Unknown", Left = "Unknown", Name = "InputBinding", PressedThreshold = "0.5", ReleasedThreshold = "0.2", ResponseCurve = "1", Right = "Unknown", Sandboxed = "false", Scale = "1", SourceAssetId = "-1", Up = "Unknown", Vector2Scale = "1,1" },
}
classes.InputContext = {
	base = "Instance", create = true, service = false,
	methods = { GetInputActions = "|s" },
	events = { InputActionsChanged = "s" },
	props = { Editor = "boolean|swnx", Enabled = "boolean|", Priority = "number|", Sink = "boolean|" },
	defaults = { ClassName = "InputContext", Enabled = "true", Name = "InputContext", Priority = "1000", Sandboxed = "false", Sink = "false", SourceAssetId = "-1" },
}
classes.InputObject = {
	base = "Instance", create = false, service = false,
	methods = { IsModifierKeyDown = "#ModifierKey|" },
	props = { Delta = "Vector3|", KeyCode = "#KeyCode|", Position = "Vector3|", UserInputState = "#UserInputState|", UserInputType = "#UserInputType|" },
	defaults = { ClassName = "InputObject", Name = "InputObject" },
}
classes.InsertService = {
	base = "Instance", create = false, service = true,
	methods = { ApproveAssetId = "number|d", ApproveAssetVersionId = "number|d", CreateMeshPartAsync = "ContentId,#CollisionFidelity,#RenderFidelity|y", GetBaseCategories = "|yd", GetBaseSets = "|yd", GetCollection = "number|yd", GetFreeDecals = "string,number|yd", GetFreeDecalsAsync = "string,number|y", GetFreeModels = "string,number|yd", GetFreeModelsAsync = "string,number|y", GetLatestAssetVersionAsync = "number|y", GetLocalFileContents = "string|s", GetUserCategories = "number|yd", GetUserSets = "number|yd", Insert = "@Instance|d", LoadAsset = "number|y", LoadAssetVersion = "number|y", LoadAssetWithBytecodeAsync = "Content|sy", LoadAssetWithFormat = "number,string|sy", LoadLocalAsset = "string|s", LoadPackageAssetAsync = "ContentId|sy", loadAsset = "number|yd" },
	props = { AllowInsertFreeModels = "boolean|nd" },
	defaults = { AllowInsertFreeModels = "false", ClassName = "InsertService", Name = "InsertService", Sandboxed = "false", SourceAssetId = "-1" },
}
classes.Instance = {
	base = "Object", create = false, service = false,
	methods = { AddTag = "string|", ClearAllChildren = "|", Clone = "|", Destroy = "|", FindFirstAncestor = "string|", FindFirstAncestorOfClass = "string|", FindFirstAncestorWhichIsA = "string|", FindFirstChild = "string,boolean?|", FindFirstChildOfClass = "string|", FindFirstChildWhichIsA = "string,boolean?|", FindFirstDescendant = "string|", GetActor = "|", GetAttribute = "string|", GetAttributeChangedSignal = "string|", GetAttributes = "|", GetChildren = "|", GetDebugId = "number?|s", GetDescendants = "|", GetFullName = "|", GetStyled = "string,string?|", GetStyledPropertyChangedSignal = "string|", GetTags = "|", HasTag = "string|", IsAncestorOf = "@Instance|", IsDescendantOf = "@Instance|", IsPropertyModified = "string|", QueryDescendants = "string|", Remove = "|d", RemoveTag = "string|", ResetPropertyToDefault = "string|", SetAttribute = "string,Variant|", WaitForChild = "string,number|", children = "|d", clone = "|d", destroy = "|d", findFirstChild = "string,boolean?|d", getChildren = "|d", isDescendantOf = "@Instance|d", remove = "|d" },
	events = { AncestryChanged = "", AttributeChanged = "", ChildAdded = "", ChildRemoved = "", DescendantAdded = "", DescendantRemoving = "", Destroying = "", StyledPropertiesChanged = "", childAdded = "d" },
	props = { Archivable = "boolean|", Capabilities = "SecurityCapabilities|", DataCost = "number|swndr", IsInSandbox = "boolean|nrx", Name = "string|", Parent = "@Instance|n", PredictionMode = "#PredictionMode|nrx", RobloxLocked = "boolean|sw", Sandboxed = "boolean|n", SourceAssetId = "number|sw", UniqueId = "UniqueId|swn", archivable = "boolean|nd" },
	defaults = { Archivable = "true", ClassName = "Instance", Name = "Instance" },
}
classes.InstanceAdornment = {
	base = "GuiBase3d", create = false, service = false,
	props = { Adornee = "@Instance|" },
	defaults = { ClassName = "InstanceAdornment", Name = "InstanceAdornment" },
}
classes.IntValue = {
	base = "ValueBase", create = true, service = false,
	events = { Changed = "", changed = "d" },
	props = { Value = "number|" },
	defaults = { ClassName = "IntValue", Name = "IntValue", Sandboxed = "false", SourceAssetId = "-1", Value = "0" },
}
classes.JointInstance = {
	base = "Instance", create = false, service = false,
	props = { Active = "boolean|nr", C0 = "CFrame|", C1 = "CFrame|", Enabled = "boolean|", Part0 = "@BasePart|", Part1 = "@BasePart|", part1 = "@BasePart|nd" },
	defaults = { ClassName = "JointInstance", Name = "JointInstance" },
}
classes.Keyframe = {
	base = "Instance", create = true, service = false,
	methods = { AddMarker = "@Instance|", AddPose = "@Instance|", GetMarkers = "|", GetPoses = "|", RemoveMarker = "@Instance|", RemovePose = "@Instance|" },
	props = { Time = "number|" },
	defaults = { ClassName = "Keyframe", Name = "Keyframe", Sandboxed = "false", SourceAssetId = "-1", Time = "0" },
}
classes.KeyframeSequence = {
	base = "AnimationClip", create = true, service = false,
	methods = { AddKeyframe = "@Instance|", GetKeyframes = "|", RemoveKeyframe = "@Instance|" },
	props = { AuthoredHipHeight = "number|sw" },
	defaults = { AuthoredHipHeight = "2", ClassName = "KeyframeSequence", Loop = "true", Name = "KeyframeSequence", Priority = "Action", Sandboxed = "false", SourceAssetId = "-1" },
}
classes.KeyframeSequenceProvider = {
	base = "Instance", create = false, service = true,
	methods = { GetAnimations = "number|yd", GetAnimationsAsync = "number|y", GetKeyframeSequence = "ContentId|sd", GetKeyframeSequenceAsync = "ContentId|y", GetKeyframeSequenceById = "number,boolean|sd", GetMemStats = "|s", RegisterActiveKeyframeSequence = "@Instance|", RegisterKeyframeSequence = "@Instance|" },
	defaults = { ClassName = "KeyframeSequenceProvider", Name = "KeyframeSequenceProvider" },
}
classes.LayerCollector = {
	base = "GuiBase2d", create = false, service = false,
	methods = { GetGuiObjectsAtPosition = "number,number|", GetLayoutNodeTree = "|d" },
	props = { Enabled = "boolean|", InputSinkEnabled = "#RolloutState|", ResetOnSpawn = "boolean|", TabKeyboardNavigation = "boolean|swn", ZIndexBehavior = "#ZIndexBehavior|" },
	defaults = { ClassName = "LayerCollector", Name = "LayerCollector" },
}
classes.Light = {
	base = "Instance", create = false, service = false,
	props = { Brightness = "number|", Color = "Color3|", Enabled = "boolean|", Shadows = "boolean|" },
	defaults = { ClassName = "Light", Name = "Light" },
}
classes.Lighting = {
	base = "Instance", create = false, service = true,
	methods = { GetMinutesAfterMidnight = "|", GetMoonDirection = "|", GetMoonPhase = "|", GetSunDirection = "|", SetMinutesAfterMidnight = "number|", getMinutesAfterMidnight = "|d", setMinutesAfterMidnight = "number|d" },
	events = { LightingChanged = "" },
	props = { Ambient = "Color3|", AmbientOcclusionIntensity = "number|", Brightness = "number|", ClockTime = "number|n", ColorShift_Bottom = "Color3|", ColorShift_Top = "Color3|", EnvironmentDiffuseScale = "number|", EnvironmentSpecularScale = "number|", ExposureCompensation = "number|", ExtendLightRangeTo120 = "#RolloutState|x", FogColor = "Color3|", FogEnd = "number|", FogStart = "number|", GeographicLatitude = "number|", GlobalShadows = "boolean|", LightAttenuationMode = "#LightAttenuationMode|", LightingStyle = "#LightingStyle|", OutdoorAmbient = "Color3|", Outlines = "boolean|d", PrioritizeLightingQuality = "boolean|", ShadowColor = "Color3|nd", ShadowSoftness = "number|", Technology = "#Technology|swd", TimeOfDay = "string|" },
	defaults = { Ambient = "0.5,0.5,0.5", Brightness = "1.98125", ClassName = "Lighting", ColorShift_Bottom = "0,0,0", ColorShift_Top = "0,0,0", EnvironmentDiffuseScale = "0", EnvironmentSpecularScale = "0", ExposureCompensation = "0", ExtendLightRangeTo120 = "Default", FogColor = "0.75,0.75,0.75", FogEnd = "100000", FogStart = "0", GeographicLatitude = "41.7333", GlobalShadows = "false", LightingStyle = "Soft", Name = "Lighting", OutdoorAmbient = "0.5,0.5,0.5", Outlines = "true", PrioritizeLightingQuality = "false", Sandboxed = "false", ShadowSoftness = "0.5", SourceAssetId = "-1", Technology = "Voxel", TimeOfDay = "14:00:00" },
}
classes.LineForce = {
	base = "Constraint", create = true, service = false,
	props = { ApplyAtCenterOfMass = "boolean|", InverseSquareLaw = "boolean|", Magnitude = "number|", MaxForce = "number|", ReactionForceEnabled = "boolean|" },
	defaults = { ApplyAtCenterOfMass = "false", ClassName = "LineForce", Color = "23", Enabled = "true", InverseSquareLaw = "false", Magnitude = "1000", MaxForce = "inf", Name = "LineForce", ReactionForceEnabled = "false", Sandboxed = "false", SourceAssetId = "-1", Visible = "false" },
}
classes.LineHandleAdornment = {
	base = "HandleAdornment", create = true, service = false,
	props = { Length = "number|", Thickness = "number|" },
	defaults = { AdornCullingMode = "Automatic", AlwaysOnTop = "false", CFrame = "0,0,0,1,0,0,0,1,0,0,0,1", ClassName = "LineHandleAdornment", Color3 = "0.0509804,0.411765,0.67451", Length = "5", Name = "LineHandleAdornment", Sandboxed = "false", SizeRelativeOffset = "0,0,0", SourceAssetId = "-1", Thickness = "1", Transparency = "0", Visible = "true", ZIndex = "-1" },
}
classes.LinearVelocity = {
	base = "Constraint", create = true, service = false,
	props = { ForceLimitMode = "#ForceLimitMode|", ForceLimitsEnabled = "boolean|", LineDirection = "Vector3|", LineVelocity = "number|", MaxAxesForce = "Vector3|", MaxForce = "number|", MaxPlanarAxesForce = "Vector2|", PlaneVelocity = "Vector2|", PrimaryTangentAxis = "Vector3|", ReactionForceEnabled = "boolean|", RelativeTo = "#ActuatorRelativeTo|", SecondaryTangentAxis = "Vector3|", VectorVelocity = "Vector3|", VelocityConstraintMode = "#VelocityConstraintMode|" },
	defaults = { ClassName = "LinearVelocity", Color = "26", Enabled = "true", ForceLimitMode = "Magnitude", ForceLimitsEnabled = "true", LineDirection = "1,0,0", LineVelocity = "-0", MaxAxesForce = "1000,1000,1000", MaxForce = "1000", MaxPlanarAxesForce = "1000,1000", Name = "LinearVelocity", PlaneVelocity = "0,0", PrimaryTangentAxis = "1,0,0", ReactionForceEnabled = "true", RelativeTo = "World", Sandboxed = "false", SecondaryTangentAxis = "0,1,0", SourceAssetId = "-1", VectorVelocity = "0,0,0", VelocityConstraintMode = "Vector", Visible = "false" },
}
classes.LocalScript = {
	base = "Script", create = true, service = false,
	defaults = { ClassName = "LocalScript", Name = "LocalScript" },
}
classes.LocalizationService = {
	base = "Instance", create = false, service = true,
	methods = { GetCorescriptLocalizations = "|", GetCountryRegionForPlayerAsync = "@Instance|y", GetIsLoadingInternalTranslations = "|s", GetTableEntries = "@Instance?|", GetTranslatorForLocaleAsync = "string|y", GetTranslatorForPlayer = "@Instance|d", GetTranslatorForPlayerAsync = "@Instance|y", IsLoadingInternalTranslationsSettingChanged = "boolean|s", PromptDownloadGameTableToCSV = "@Instance|sy", PromptExportToCSVs = "|sy", PromptImportFromCSVs = "|sy", PromptUploadCSVToGameTable = "|sy", SetRobloxLocaleId = "string|s", StartTextScraper = "|s", StopTextScraper = "|s" },
	events = { AutoTranslateWillRun = "s" },
	props = { ForcePlayModeGameLocaleId = "string|swn", ForcePlayModeRobloxLocaleId = "string|swn", IsTextScraperRunning = "boolean|sw", RobloxForcePlayModeGameLocaleId = "string|swn", RobloxForcePlayModeRobloxLocaleId = "string|swn", RobloxLocaleId = "string|nr", SystemLocaleId = "string|nr" },
	defaults = { ClassName = "LocalizationService", Name = "LocalizationService", Sandboxed = "false", SourceAssetId = "-1" },
}
classes.LocalizationTable = {
	base = "Instance", create = true, service = false,
	methods = { GetContents = "|d", GetEntries = "|", GetString = "string,string|d", GetTranslator = "string|", RemoveEntry = "string,string,string|", RemoveEntryValue = "string,string,string,string|", RemoveKey = "string|d", RemoveTargetLocale = "string|", SetContents = "string|d", SetEntries = "Variant|", SetEntry = "string,string,string|d", SetEntryContext = "string,string,string,string|", SetEntryExample = "string,string,string,string|", SetEntryKey = "string,string,string,string|", SetEntrySource = "string,string,string,string|", SetEntryValue = "string,string,string,string,string|", SetIsExemptFromUGCAnalytics = "boolean|s" },
	props = { DevelopmentLanguage = "string|nd", Root = "@Instance|nd", SourceLocaleId = "string|" },
	defaults = { ClassName = "LocalizationTable", Name = "LocalizationTable", Sandboxed = "false", SourceAssetId = "-1", SourceLocaleId = "en-us" },
}
classes.LogService = {
	base = "Instance", create = false, service = true,
	methods = { ClearOutput = "|", Error = "string,Dictionary?|", ExecuteScript = "string|s", GetHttpResultHistory = "|s", GetLogHistory = "|", GetLogHistoryAsync = "number|y", GetLogger = "string|", Info = "string,Dictionary?|", Log = "#MessageType,string,Dictionary?|", Output = "string,Dictionary?|", RequestHttpResultApproved = "|s", RequestServerHttpResult = "|s", RequestServerOutput = "|s", Warn = "string,Dictionary?|" },
	events = { HttpResultOut = "s", MessageOut = "", OnHttpResultApproved = "s", ServerContextOut = "s", ServerHttpResultOut = "s", ServerMessageOut = "s" },
	defaults = { ClassName = "LogService", Name = "LogService" },
}
classes.LuaSourceContainer = {
	base = "Instance", create = false, service = false,
	defaults = { ClassName = "LuaSourceContainer", Name = "LuaSourceContainer" },
}
classes.ManualSurfaceJointInstance = {
	base = "JointInstance", create = false, service = false,
	defaults = { ClassName = "ManualSurfaceJointInstance", Name = "ManualSurfaceJointInstance" },
}
classes.ManualWeld = {
	base = "ManualSurfaceJointInstance", create = true, service = false,
	defaults = { C0 = "0,0,0,1,0,0,0,1,0,0,0,1", C1 = "0,0,0,1,0,0,0,1,0,0,0,1", ClassName = "ManualWeld", Enabled = "true", Name = "ManualWeld", Sandboxed = "false", SourceAssetId = "-1" },
}
classes.MarketplaceService = {
	base = "Instance", create = false, service = true,
	callbacks = { ProcessReceipt = "" },
	methods = { BindReceiptHandler = "#ReceiptType,Function,Array?|", CanUsersTransferRobuxAsync = "@Player,number|y", ClearProductInfoCaches = "|s", GetAvailableSubscriptionProductsAsync = "string|sy", GetDeveloperProductsAsync = "|y", GetPassOwnershipAsync = "@Player,number|y", GetProductInfo = "number,#InfoType?|yd", GetProductInfoAsync = "number,#InfoType?|y", GetRobloxSubscriptionDetailsAsync = "@Player|y", GetRobuxBalance = "|sy", GetSubscriptionProductInfoAsync = "string|y", GetSubscriptionPurchaseInfoAsync = "string|sy", GetUserSubscriptionDetailsAsync = "@Player,string|y", GetUserSubscriptionDetailsInternalAsync = "string|sy", GetUserSubscriptionPaymentHistoryAsync = "@Player,string|y", GetUserSubscriptionStatusAsync = "@Player,string|y", GetUsersPriceLevelsAsync = "Array|y", IsPurchaseSimulated = "|s", OpenShop = "@Player|", PerformBulkPurchase = "Dictionary,Dictionary|sy", PerformCancelSubscription = "string|sy", PerformPurchase = "#InfoType,number,number,string,boolean,string?,string?,string?,string?,number?,string?,Dictionary?|sy", PerformPurchaseV2 = "#InfoType,number,number,string,boolean,Dictionary|sy", PerformSubscriptionPurchase = "string|sy", PerformSubscriptionPurchaseV2 = "string,string|sy", PerformSubscriptionPurchaseV3Async = "string,string,string,string,number?|sy", PerformSubscriptionPurchaseWithRobuxAsync = "string,number|sy", PlayerCanMakePurchases = "@Instance|s", PlayerOwnsAsset = "@Instance,number|yd", PlayerOwnsAssetAsync = "@Instance,number|y", PlayerOwnsBundle = "@Player,number|yd", PlayerOwnsBundleAsync = "@Player,number|y", PrepareCollectiblesPurchase = "@Instance,number,string,string,string,number|s", PromptBulkPurchase = "@Player,Array,Dictionary|", PromptBundlePurchase = "@Instance,number|", PromptCancelSubscription = "@Player,string|", PromptCollectiblesPurchase = "@Instance,number,string,string,string,number|s", PromptGamePassPurchase = "@Instance,number|", PromptNativePurchase = "@Instance,string|s", PromptNativePurchaseWithContext = "string,Dictionary?|s", PromptNativePurchaseWithLocalPlayer = "string|s", PromptNativePurchaseWithLocalPlayerWithPaymentSessionId = "string,string|s", PromptNativePurchaseWithPaymentSessionId = "@Instance,string,string|s", PromptPremiumPurchase = "@Instance|d", PromptProductPurchase = "@Instance,number,boolean?,#CurrencyType?|", PromptPurchase = "@Instance,number,boolean?,#CurrencyType?|", PromptRobloxPurchase = "number,boolean|s", PromptRobloxSubscriptionPurchase = "@Player|", PromptRobuxTransferAsync = "@Player,number,number|y", PromptSubscriptionPurchase = "@Player,string|", PromptThirdPartyPurchase = "@Instance,string|s", PromptVIPServerPurchase = "@Player|", RankProductsAsync = "Array|y", RecommendTopProductsAsync = "Array|y", RedeemGamePassFreeTrial = "@Player,number,string,string|s", RefreshBulkPurchase = "string,Dictionary?|s", ReportAssetSale = "string,number|s", ReportRobuxUpsellStarted = "|s", SignalAssetTypePurchased = "@Instance,#AssetType|s", SignalCheckPlayerHasRobloxSubscription = "|s", SignalClientPurchaseSuccess = "string,number,number|s", SignalMockPurchasePremium = "|s", SignalMockPurchaseRobloxSubscription = "|s", SignalPromptBulkPurchaseFinished = "#MarketplaceBulkPurchasePromptStatus,Dictionary|s", SignalPromptBundlePurchaseFinished = "@Instance,number,boolean|s", SignalPromptGamePassPurchaseFinished = "@Instance,number,boolean|s", SignalPromptPremiumPurchaseFinished = "boolean|s", SignalPromptProductPurchaseFinished = "number,number,boolean|s", SignalPromptPurchaseFinished = "@Instance,number,boolean|s", SignalPromptRobloxSubscriptionPurchaseFinished = "string,boolean|s", SignalPromptSubscriptionPurchaseFinished = "string,boolean|s", SignalRobuxTransferCompleted = "number|s", SignalServerLuaDialogClosed = "boolean|s", SignalUserSubscriptionStatusChanged = "string|s", UserOwnsGamePassAsync = "number,number|y" },
	events = { ClientLuaDialogRequested = "s", ClientPurchaseSuccess = "s", GamePassFreeTrialRedeemed = "s", NativePurchaseFinished = "s", NativePurchaseFinishedV2 = "s", NativePurchaseFinishedWithLocalPlayer = "s", NativePurchaseFinishedWithLocalPlayerV2 = "s", OpenShopRequested = "s", PrepareCollectiblesPurchaseRequested = "s", PromptBulkPurchaseFinished = "", PromptBulkPurchaseRefreshed = "s", PromptBulkPurchaseRequested = "s", PromptBulkPurchaseRequestedV2 = "s", PromptBulkPurchaseRequestedV3 = "s", PromptBundlePurchaseFinished = "", PromptBundlePurchaseRequested = "s", PromptCancelSubscriptionRequested = "s", PromptCollectibleBundlePurchaseRequested = "s", PromptCollectiblesPurchaseRequested = "s", PromptGamePassPurchaseFinished = "", PromptGamePassPurchaseRequested = "s", PromptPremiumPurchaseFinished = "", PromptPremiumPurchaseRequested = "s", PromptProductPurchaseFinished = "", PromptProductPurchaseRequested = "s", PromptPurchaseFinished = "", PromptPurchaseRequested = "s", PromptPurchaseRequestedV2 = "s", PromptRobloxPurchaseRequested = "s", PromptRobloxSubscriptionPurchaseFinished = "", PromptRobloxSubscriptionPurchaseRequested = "s", PromptRobuxTransferRequested = "s", PromptRobuxTransferSubscriptionUpsellRequested = "s", PromptRobuxTransferSubscriptionUpsellRequestedV2 = "s", PromptSubscriptionPurchaseFinished = "", PromptSubscriptionPurchaseRequested = "s", PromptVIPServerPurchaseRequested = "s", RefreshBulkPurchaseRequested = "s", RobuxTransferCompleted = "s", ServerPurchaseVerification = "s", ThirdPartyPurchaseFinished = "s", UserSubscriptionStatusChanged = "s" },
	defaults = { ClassName = "MarketplaceService", Name = "MarketplaceService" },
}
classes.MaterialService = {
	base = "Instance", create = false, service = true,
	methods = { GetBaseMaterialOverride = "#Material|", GetIsMaterialActionAsToolEnabled = "|s", GetMaterialOverrideChanged = "#Material|s", GetMaterialVariant = "#Material,string|", GetOverrideStatus = "#Material|s", SetBaseMaterialOverride = "#Material,string|", SetCurrentMaterial = "#Material,string|s", SetUse2022Materials = "boolean|", ToggleMaterialFillToolEnabled = "|s" },
	events = { MaterialFillToolEnabledChanged = "s", OverrideStatusChanged = "s" },
	props = { AsphaltName = "string|swx", BasaltName = "string|swx", BrickName = "string|swx", CardboardName = "string|swx", CarpetName = "string|swx", CeramicTilesName = "string|swx", ClayRoofTilesName = "string|swx", CobblestoneName = "string|swx", ConcreteName = "string|swx", CorrodedMetalName = "string|swx", CrackedLavaName = "string|swx", DiamondPlateName = "string|swx", FabricName = "string|swx", FoilName = "string|swx", GlacierName = "string|swx", GraniteName = "string|swx", GrassName = "string|swx", GroundName = "string|swx", IceName = "string|swx", LeafyGrassName = "string|swx", LeatherName = "string|swx", LimestoneName = "string|swx", MarbleName = "string|swx", MetalName = "string|swx", MudName = "string|swx", PavementName = "string|swx", PebbleName = "string|swx", PlasterName = "string|swx", PlasticName = "string|swx", RockName = "string|swx", RoofShinglesName = "string|swx", RubberName = "string|swx", SaltName = "string|swx", SandName = "string|swx", SandstoneName = "string|swx", SlateName = "string|swx", SmoothPlasticName = "string|swx", SnowName = "string|swx", Use2022Materials = "boolean|swn", WoodName = "string|swx", WoodPlanksName = "string|swx" },
	defaults = { AsphaltName = "Asphalt", BasaltName = "Basalt", BrickName = "Brick", CardboardName = "Cardboard", CarpetName = "Carpet", CeramicTilesName = "CeramicTiles", ClassName = "MaterialService", ClayRoofTilesName = "ClayRoofTiles", CobblestoneName = "Cobblestone", ConcreteName = "Concrete", CorrodedMetalName = "CorrodedMetal", CrackedLavaName = "CrackedLava", DiamondPlateName = "DiamondPlate", FabricName = "Fabric", FoilName = "Foil", GlacierName = "Glacier", GraniteName = "Granite", GrassName = "Grass", GroundName = "Ground", IceName = "Ice", LeafyGrassName = "LeafyGrass", LeatherName = "Leather", LimestoneName = "Limestone", MarbleName = "Marble", MetalName = "Metal", MudName = "Mud", Name = "MaterialService", PavementName = "Pavement", PebbleName = "Pebble", PlasterName = "Plaster", PlasticName = "Plastic", RockName = "Rock", RoofShinglesName = "RoofShingles", RubberName = "Rubber", SaltName = "Salt", SandName = "Sand", Sandboxed = "false", SandstoneName = "Sandstone", SlateName = "Slate", SmoothPlasticName = "SmoothPlastic", SnowName = "Snow", SourceAssetId = "-1", WoodName = "Wood", WoodPlanksName = "WoodPlanks" },
}
classes.MaterialVariant = {
	base = "Instance", create = true, service = false,
	props = { AlphaMode = "#AlphaMode|", BaseMaterial = "#Material|w", ColorMap = "ContentId|sw", ColorMapContent = "Content|sw", CustomPhysicalProperties = "PhysicalProperties|", EmissiveMaskContent = "Content|sw", EmissiveStrength = "number|", EmissiveTint = "Color3|", MaterialPattern = "#MaterialPattern|", MetalnessMap = "ContentId|sw", MetalnessMapContent = "Content|sw", NormalMap = "ContentId|sw", NormalMapContent = "Content|sw", RoughnessMap = "ContentId|sw", RoughnessMapContent = "Content|sw", StudsPerTile = "number|" },
	defaults = { BaseMaterial = "Plastic", ClassName = "MaterialVariant", EmissiveStrength = "1", EmissiveTint = "1,1,1", MaterialPattern = "Regular", Name = "MaterialVariant", Sandboxed = "false", SourceAssetId = "-1", StudsPerTile = "10" },
}
classes.MemoryStoreService = {
	base = "Instance", create = true, service = true,
	methods = { GetDistributedCounter = "string|", GetHashMap = "string|", GetQueue = "string,number?|", GetSortedMap = "string|" },
	defaults = { ClassName = "MemoryStoreService", Name = "MemoryStoreService", Sandboxed = "false", SourceAssetId = "-1" },
}
classes.MeshPart = {
	base = "TriangleMeshPart", create = true, service = false,
	methods = { ApplyMesh = "@Instance|", GetSurfaceSlotsAsync = "|y" },
	props = { DoubleSided = "boolean|", HasJointOffset = "boolean|wd", HasSkinnedMesh = "boolean|w", JointOffset = "Vector3|wd", MeshContent = "Content|w", MeshId = "ContentId|w", RenderFidelity = "#RenderFidelity|n", TextureContent = "Content|", TextureID = "ContentId|" },
	defaults = { Anchored = "false", AudioCanCollide = "true", BackParamA = "-0.5", BackParamB = "0.5", BackSurface = "Smooth", BackSurfaceInput = "NoInput", BottomParamA = "-0.5", BottomParamB = "0.5", BottomSurface = "Smooth", BottomSurfaceInput = "NoInput", CFrame = "0,0,0,1,0,0,0,1,0,0,0,1", CanCollide = "true", CanQuery = "true", CanTouch = "true", CastShadow = "true", ClassName = "MeshPart", CollisionGroup = "Default", CollisionGroupId = "0", Color = "0.639216,0.635294,0.647059", DoubleSided = "false", EnableFluidForces = "true", FrontParamA = "-0.5", FrontParamB = "0.5", FrontSurface = "Smooth", FrontSurfaceInput = "NoInput", HasJointOffset = "false", HasSkinnedMesh = "false", JointOffset = "0,0,0", LeftParamA = "-0.5", LeftParamB = "0.5", LeftSurface = "Smooth", LeftSurfaceInput = "NoInput", Locked = "false", Massless = "false", Material = "Plastic", MaterialVariant = "", Name = "MeshPart", PivotOffset = "0,0,0,1,0,0,0,1,0,0,0,1", Reflectance = "0", RenderFidelity = "Automatic", RightParamA = "-0.5", RightParamB = "0.5", RightSurface = "Smooth", RightSurfaceInput = "NoInput", RootPriority = "0", RotVelocity = "0,0,0", Sandboxed = "false", Size = "4,1.2,2", SourceAssetId = "-1", TopParamA = "-0.5", TopParamB = "0.5", TopSurface = "Smooth", TopSurfaceInput = "NoInput", Transparency = "0", UnscaledCofm = "0,0,0", UnscaledVolInertiaDiags = "1.66667e-31,1.66667e-31,1.66667e-31", UnscaledVolInertiaOffDiags = "0,0,0", UnscaledVolume = "1e-18", Velocity = "0,0,0" },
}
classes.MessagingService = {
	base = "Instance", create = false, service = true,
	methods = { PublishAsync = "string,Variant|y", SubscribeAsync = "string,Function|y" },
	defaults = { ClassName = "MessagingService", Name = "MessagingService" },
}
classes.Model = {
	base = "PVInstance", create = true, service = false,
	methods = { AddPersistentPlayer = "@Player?|", BreakJoints = "|d", GetBoundingBox = "|", GetExtentsSize = "|", GetModelCFrame = "|d", GetModelSize = "|d", GetPersistentPlayers = "|", GetPrimaryPartCFrame = "|d", GetScale = "|", MakeJoints = "|d", MoveTo = "Vector3|", RemovePersistentPlayer = "@Player?|", ResetOrientationToIdentity = "|d", ScaleTo = "number|", SetIdentityOrientation = "|d", SetPrimaryPartCFrame = "CFrame|d", TranslateBy = "Vector3|", breakJoints = "|d", makeJoints = "|d", move = "Vector3|d", moveTo = "Vector3|d" },
	props = { ExplorerIconContent = "Content|", LevelOfDetail = "#ModelLevelOfDetail|", ModelStreamingMode = "#ModelStreamingMode|", PrimaryPart = "@BasePart|", Scale = "number|nx", WorldPivot = "CFrame|n" },
	defaults = { ClassName = "Model", LevelOfDetail = "Automatic", ModelStreamingMode = "Default", Name = "Model", Sandboxed = "false", Scale = "1", SourceAssetId = "-1" },
}
classes.ModuleScript = {
	base = "LuaSourceContainer", create = true, service = false,
	props = { LinkedSource = "ContentId|d", Source = "ProtectedString|" },
	defaults = { ClassName = "ModuleScript", LinkedSource = "", Name = "ModuleScript", Sandboxed = "false", Source = "", SourceAssetId = "-1" },
}
classes.Motor = {
	base = "JointInstance", create = true, service = false,
	methods = { SetDesiredAngle = "number|" },
	props = { CurrentAngle = "number|n", DesiredAngle = "number|", MaxVelocity = "number|" },
	defaults = { C0 = "0,0,0,1,0,0,0,1,0,0,0,1", C1 = "0,0,0,1,0,0,0,1,0,0,0,1", ClassName = "Motor", DesiredAngle = "0", Enabled = "true", MaxVelocity = "0", Name = "Motor", Sandboxed = "false", SourceAssetId = "-1" },
}
classes.Motor6D = {
	base = "Motor", create = true, service = false,
	props = { ChildName = "string|nrx", EnableSkinning = "boolean|sw", ParentName = "string|nrx", Transform = "CFrame|n" },
	defaults = { ClassName = "Motor6D", Name = "Motor6D" },
}
classes.Mouse = {
	base = "Instance", create = false, service = false,
	events = { Button1Down = "", Button1Up = "", Button2Down = "", Button2Up = "", Idle = "", KeyDown = "d", KeyUp = "d", Move = "", WheelBackward = "", WheelForward = "", keyDown = "d" },
	props = { Hit = "CFrame|nr", Icon = "ContentId|", IconContent = "Content|", Origin = "CFrame|nr", Target = "@BasePart|nr", TargetFilter = "@Instance|", TargetSurface = "#NormalId|nr", UnitRay = "Ray|nr", ViewSizeX = "number|nr", ViewSizeY = "number|nr", X = "number|nr", Y = "number|nr", hit = "CFrame|ndr", target = "@BasePart|ndr" },
	defaults = { ClassName = "Mouse", Name = "Mouse" },
}
classes.NoCollisionConstraint = {
	base = "Instance", create = true, service = false,
	props = { Enabled = "boolean|", Part0 = "@BasePart|", Part1 = "@BasePart|" },
	defaults = { ClassName = "NoCollisionConstraint", Enabled = "true", Name = "NoCollisionConstraint", Sandboxed = "false", SourceAssetId = "-1" },
}
classes.NumberPose = {
	base = "PoseBase", create = true, service = false,
	props = { Value = "number|" },
	defaults = { ClassName = "NumberPose", EasingDirection = "In", EasingStyle = "Linear", Name = "NumberPose", Sandboxed = "false", SourceAssetId = "-1", Value = "0", Weight = "1" },
}
classes.NumberValue = {
	base = "ValueBase", create = true, service = false,
	events = { Changed = "", changed = "d" },
	props = { Value = "number|" },
	defaults = { ClassName = "NumberValue", Name = "NumberValue", Sandboxed = "false", SourceAssetId = "-1", Value = "0" },
}
classes.Object = {
	base = "<<<ROOT>>>", create = false, service = false,
	methods = { GetPropertyChangedSignal = "string|", IsA = "string|", isA = "string|d" },
	events = { Changed = "" },
	props = { ClassName = "string|nr", className = "string|ndr" },
	defaults = { ClassName = "Object" },
}
classes.ObjectValue = {
	base = "ValueBase", create = true, service = false,
	events = { Changed = "", changed = "d" },
	props = { Value = "@Instance|" },
	defaults = { ClassName = "ObjectValue", Name = "ObjectValue", Sandboxed = "false", SourceAssetId = "-1" },
}
classes.OrderedDataStore = {
	base = "GlobalDataStore", create = false, service = false,
	methods = { GetSortedAsync = "boolean,number,Variant,Variant|y" },
	defaults = { ClassName = "OrderedDataStore", Name = "OrderedDataStore" },
}
classes.PVAdornment = {
	base = "GuiBase3d", create = false, service = false,
	props = { Adornee = "@PVInstance|" },
	defaults = { ClassName = "PVAdornment", Name = "PVAdornment" },
}
classes.PVInstance = {
	base = "Instance", create = false, service = false,
	methods = { GetPivot = "|", PivotTo = "CFrame|" },
	props = { Origin = "CFrame|nx", ["Pivot Offset"] = "CFrame|nx" },
	defaults = { ClassName = "PVInstance", Name = "PVInstance" },
}
classes.Pants = {
	base = "Clothing", create = true, service = false,
	props = { PantsTemplate = "ContentId|", PantsTemplateContent = "Content|" },
	defaults = { ClassName = "Pants", Color3 = "1,1,1", Name = "Pants", PantsTemplate = "", Sandboxed = "false", SourceAssetId = "-1" },
}
classes.Part = {
	base = "FormFactorPart", create = true, service = false,
	props = { Shape = "#PartType|n" },
	defaults = { Anchored = "false", AudioCanCollide = "true", BackParamA = "-0.5", BackParamB = "0.5", BackSurface = "Smooth", BackSurfaceInput = "NoInput", BottomParamA = "-0.5", BottomParamB = "0.5", BottomSurface = "Inlet", BottomSurfaceInput = "NoInput", CFrame = "0,0,0,1,0,0,0,1,0,0,0,1", CanCollide = "true", CanQuery = "true", CanTouch = "true", CastShadow = "true", ClassName = "Part", CollisionGroup = "Default", CollisionGroupId = "0", Color = "0.639216,0.635294,0.647059", EnableFluidForces = "true", FormFactor = "Brick", FrontParamA = "-0.5", FrontParamB = "0.5", FrontSurface = "Smooth", FrontSurfaceInput = "NoInput", LeftParamA = "-0.5", LeftParamB = "0.5", LeftSurface = "Smooth", LeftSurfaceInput = "NoInput", Locked = "false", Massless = "false", Material = "Plastic", MaterialVariant = "", Name = "Part", PivotOffset = "0,0,0,1,0,0,0,1,0,0,0,1", Reflectance = "0", RightParamA = "-0.5", RightParamB = "0.5", RightSurface = "Smooth", RightSurfaceInput = "NoInput", RootPriority = "0", RotVelocity = "0,0,0", Sandboxed = "false", Shape = "Block", Size = "4,1.2,2", SourceAssetId = "-1", TopParamA = "-0.5", TopParamB = "0.5", TopSurface = "Studs", TopSurfaceInput = "NoInput", Transparency = "0", Velocity = "0,0,0" },
}
classes.PartAdornment = {
	base = "GuiBase3d", create = false, service = false,
	props = { Adornee = "@BasePart|" },
	defaults = { ClassName = "PartAdornment", Name = "PartAdornment" },
}
classes.PartOperation = {
	base = "TriangleMeshPart", create = true, service = false,
	methods = { SubstituteGeometry = "@Instance|" },
	props = { RenderFidelity = "#RenderFidelity|", SmoothingAngle = "number|", TriangleCount = "number|w", UsePartColor = "boolean|" },
	defaults = { Anchored = "false", AudioCanCollide = "true", BackParamA = "-0.5", BackParamB = "0.5", BackSurface = "Smooth", BackSurfaceInput = "NoInput", BottomParamA = "-0.5", BottomParamB = "0.5", BottomSurface = "Smooth", BottomSurfaceInput = "NoInput", CFrame = "0,0,0,1,0,0,0,1,0,0,0,1", CanCollide = "true", CanQuery = "true", CanTouch = "true", CastShadow = "true", ClassName = "PartOperation", CollisionGroup = "Default", CollisionGroupId = "0", Color = "1,1,1", EnableFluidForces = "true", FrontParamA = "-0.5", FrontParamB = "0.5", FrontSurface = "Smooth", FrontSurfaceInput = "NoInput", LeftParamA = "-0.5", LeftParamB = "0.5", LeftSurface = "Smooth", LeftSurfaceInput = "NoInput", Locked = "false", Massless = "false", Material = "Plastic", MaterialVariant = "", Name = "PartOperation", PivotOffset = "0,0,0,1,0,0,0,1,0,0,0,1", Reflectance = "0", RenderFidelity = "Automatic", RightParamA = "-0.5", RightParamB = "0.5", RightSurface = "Smooth", RightSurfaceInput = "NoInput", RootPriority = "0", RotVelocity = "0,0,0", Sandboxed = "false", Size = "4,1.2,2", SmoothingAngle = "0", SourceAssetId = "-1", TopParamA = "-0.5", TopParamB = "0.5", TopSurface = "Smooth", TopSurfaceInput = "NoInput", Transparency = "0", UnscaledCofm = "0,0,0", UnscaledVolInertiaDiags = "0.166667,0.166667,0.166667", UnscaledVolInertiaOffDiags = "0,0,0", UnscaledVolume = "1", UsePartColor = "false", Velocity = "0,0,0" },
}
classes.ParticleEmitter = {
	base = "Instance", create = true, service = false,
	methods = { Clear = "|", Emit = "number?|", FastForward = "number|s" },
	props = { Acceleration = "Vector3|", AlphaErosion = "NumberSequence|", BaseWarpStrength = "NumberSequence|", Brightness = "number|", Color = "ColorSequence|", DetailContent = "Content|", DetailEnabled = "boolean|", DetailRotSpeed = "NumberRange|", DetailRotation = "NumberRange|", DetailScrollSpeedX = "NumberSequence|", DetailScrollSpeedY = "NumberSequence|", DetailSize = "NumberSequence|", DetailSquash = "NumberSequence|", DetailWarpStrength = "NumberSequence|", Drag = "number|", EmissionDirection = "#NormalId|", Enabled = "boolean|", FlipbookBlendFrames = "boolean|", FlipbookFramerate = "NumberRange|", FlipbookIncompatible = "string|", FlipbookLayout = "#ParticleFlipbookLayout|", FlipbookMode = "#ParticleFlipbookMode|", FlipbookSizeX = "number|", FlipbookSizeY = "number|", FlipbookStartRandom = "boolean|", Lifetime = "NumberRange|", LightEmission = "number|", LightInfluence = "number|", LocalTransparencyModifier = "number|n", LockedToPart = "boolean|", Orientation = "#ParticleOrientation|", Rate = "number|", RotSpeed = "NumberRange|", Rotation = "NumberRange|", Shape = "#ParticleEmitterShape|", ShapeInOut = "#ParticleEmitterShapeInOut|", ShapePartial = "number|", ShapeStyle = "#ParticleEmitterShapeStyle|", Size = "NumberSequence|", Speed = "NumberRange|", SpreadAngle = "Vector2|", Squash = "NumberSequence|", Texture = "ContentId|", TextureContent = "Content|", TimeScale = "number|", Transparency = "NumberSequence|", VelocityInheritance = "number|", VelocitySpread = "number|nd", WarpContent = "Content|", WarpEnabled = "boolean|", WarpRotSpeed = "NumberRange|", WarpRotation = "NumberRange|", WarpScrollSpeedX = "NumberSequence|", WarpScrollSpeedY = "NumberSequence|", WarpSize = "NumberSequence|", WarpSquash = "NumberSequence|", WindAffectsDrag = "boolean|", ZOffset = "number|" },
	defaults = { Acceleration = "0,0,0", Brightness = "1", ClassName = "ParticleEmitter", Color = "0,1,1,1;1,1,1,1", Drag = "0", EmissionDirection = "Top", Enabled = "true", FlipbookFramerate = "1,1", FlipbookIncompatible = "Particle texture must be 1024 by 1024 to use flipbooks.", FlipbookLayout = "None", FlipbookMode = "Loop", FlipbookSizeX = "1", FlipbookSizeY = "1", FlipbookStartRandom = "false", Lifetime = "5,10", LightEmission = "0", LightInfluence = "0", LockedToPart = "false", Name = "ParticleEmitter", Orientation = "FacingCamera", Rate = "20", RotSpeed = "0,0", Rotation = "0,0", Sandboxed = "false", Shape = "Box", ShapeInOut = "Outward", ShapePartial = "1", ShapeStyle = "Volume", Size = "0,1,0;1,1,0", SourceAssetId = "-1", Speed = "5,5", SpreadAngle = "0,0", Squash = "0,0,0;1,0,0", Texture = "rbxasset://textures/particles/sparkles_main.dds", TimeScale = "1", Transparency = "0,0,0;1,0,0", VelocityInheritance = "0", WindAffectsDrag = "false", ZOffset = "0" },
}
classes.Path2D = {
	base = "GuiBase", create = true, service = false,
	methods = { GetBoundingRect = "|", GetControlPoint = "number|", GetControlPoints = "|", GetLength = "|", GetMaxControlPoints = "|", GetPositionOnCurve = "number|", GetPositionOnCurveArcLength = "number|", GetSegmentCount = "|s", GetTangentOnCurve = "number|", GetTangentOnCurveArcLength = "number|", InsertControlPoint = "number,Path2DControlPoint|", RemoveControlPoint = "number|", SetControlPoints = "Array|", UpdateControlPoint = "number,Path2DControlPoint|" },
	events = { ControlPointChanged = "" },
	props = { Closed = "boolean|", Color3 = "Color3|", SelectedControlPoint = "number|swn", SelectedControlPointData = "Path2DControlPoint|swn", Thickness = "number|", Transparency = "number|sw", Visible = "boolean|", ZIndex = "number|" },
	defaults = { ClassName = "Path2D", Closed = "false", Color3 = "0,0,0", Name = "Path2D", Sandboxed = "false", SourceAssetId = "-1", Thickness = "1", Transparency = "0", Visible = "true", ZIndex = "1" },
}
classes.PathfindingModifier = {
	base = "Instance", create = true, service = false,
	props = { Label = "string|", PassThrough = "boolean|" },
	defaults = { ClassName = "PathfindingModifier", Label = "", Name = "PathfindingModifier", PassThrough = "false", Sandboxed = "false", SourceAssetId = "-1" },
}
classes.PathfindingService = {
	base = "Instance", create = false, service = true,
	methods = { ComputeRawPathAsync = "Vector3,Vector3,number|yd", ComputeSmoothPathAsync = "Vector3,Vector3,number|yd", CreatePath = "Dictionary?|", FindPathAsync = "Vector3,Vector3|y" },
	props = { EmptyCutoff = "number|nd" },
	defaults = { ClassName = "PathfindingService", Name = "PathfindingService" },
}
classes.PhysicsService = {
	base = "Instance", create = false, service = true,
	methods = { CollisionGroupContainsPart = "string,@BasePart|d", CollisionGroupSetCollidable = "string,string,boolean|", CollisionGroupsAreCollidable = "string,string|", CreateCollisionGroup = "string|d", GetCollisionGroupId = "string|d", GetCollisionGroupName = "number|d", GetCollisionGroups = "|d", GetMaxCollisionGroups = "|", GetRegisteredCollisionGroups = "|", IkSolve = "@BasePart,CFrame,number,number|s", IsCollisionGroupRegistered = "string|", LocalIkSolve = "@BasePart,CFrame,number,number|s", RegisterCollisionGroup = "string|", RemoveCollisionGroup = "string|d", RenameCollisionGroup = "string,string|", SetPartCollisionGroup = "@BasePart,string|d", UnregisterCollisionGroup = "string|" },
	defaults = { ClassName = "PhysicsService", Name = "PhysicsService", Sandboxed = "false", SourceAssetId = "-1" },
}
classes.PitchShiftSoundEffect = {
	base = "SoundEffect", create = true, service = false,
	props = { Octave = "number|" },
	defaults = { ClassName = "PitchShiftSoundEffect", Enabled = "true", Name = "PitchShiftSoundEffect", Octave = "1.25", Priority = "0", Sandboxed = "false", SourceAssetId = "-1" },
}
classes.Player = {
	base = "Instance", create = true, service = false,
	methods = { AddReplicationFocus = "@BasePart|", AddReplicationFocusPosition = "Vector3,number|s", AddToBlockList = "Array|s", ClearCachedAvatarAppearance = "|", ClearCharacterAppearance = "|", DistanceFromCharacter = "Vector3|", GetBlockListInitialized = "|s", GetCameraState = "|", GetCanManageAsync = "|sy", GetFriendStatus = "@Player|s", GetFriendsInServerAsync = "|y", GetFriendsInUniverseAsync = "|y", GetFriendsOnline = "number?|yd", GetFriendsOnlineAsync = "number?|y", GetFriendsWhoPlayedAsync = "|y", GetGameSessionID = "|s", GetGlobalUserId = "|s", GetJoinData = "|", GetMouse = "|", GetNetworkPing = "|", GetRankInGroup = "number|yd", GetRankInGroupAsync = "number|yd", GetRoleInGroup = "number|yd", GetRoleInGroupAsync = "number|yd", GetSeatRequested = "|s", GetToolRequested = "|s", GetUnder13 = "|s", HasAppearanceLoaded = "|", HasBlockedPlayer = "number|s", HasSpawnEffectPlayed = "|s", IsBestFriendsWith = "number|yd", IsFriendsWith = "number|yd", IsFriendsWithAsync = "number|y", IsInGroup = "number|yd", IsInGroupAsync = "number|y", IsVerified = "#VerifiedLevel?|", Kick = "string?|", LoadBoolean = "string|d", LoadCharacter = "|yd", LoadCharacterAppearance = "@Instance|d", LoadCharacterAsync = "|y", LoadCharacterBlocking = "|syd", LoadCharacterWithAvatarRulesAsync = "Variant|y", LoadCharacterWithHumanoidDescription = "@HumanoidDescription,#AssetTypeVerification?|yd", LoadCharacterWithHumanoidDescriptionAsync = "@HumanoidDescription,#AssetTypeVerification?|y", LoadData = "|sd", LoadInstance = "string|d", LoadNumber = "string|d", LoadString = "string|d", Move = "Vector3,boolean?|", NotifyAgeCheckPassed = "|s", OverrideStreamingRadii = "number,number|s", PinStreamingForInstance = "@Instance,number|s", PinStreamingForInstanceByUniqueId = "string,number|s", PromptAgeCheck = "|", PromptSecurityChallengeAsync = "|sy", RemoveCharacter = "|s", RemoveReplicationFocus = "@BasePart|", RemoveReplicationFocusPosition = "Vector3,number|s", RequestFriendship = "@Player|s", RequestSeat = "@Instance|s", RequestStreamAroundAsync = "Vector3,number?|y", RequestTool = "@Instance|s", RevokeFriendship = "@Player|s", SaveBoolean = "string,boolean|d", SaveData = "|sd", SaveInstance = "string,@Instance|d", SaveNumber = "string,number|d", SaveString = "string,string|d", SetAccountAge = "number|s", SetBlockListInitialized = "|s", SetCharacterAppearanceJson = "string|s", SetChatTranslationSettingsLocaleId = "string|s", SetExperienceSettingsLocaleId = "string|s", SetHasRobloxSubscription = "boolean|s", SetMembershipType = "#MembershipType|s", SetModerationAccessKey = "string|s", SetSuperSafeChat = "boolean|s", SetUnder13 = "boolean|sd", UnpinStreamingForInstance = "@Instance,number|s", UpdatePlayerBlocked = "number,boolean|s", WaitForDataReady = "|yd", isFriendsWith = "number|yd", loadBoolean = "string|d", loadInstance = "string|d", loadNumber = "string|d", loadString = "string|d", saveBoolean = "string,boolean|d", saveInstance = "string,@Instance|d", saveNumber = "string,number|d", saveString = "string,string|d", waitForDataReady = "|yd" },
	events = { BlockListChanged = "s", CharacterAdded = "", CharacterAppearanceLoaded = "", CharacterRemoving = "", Chatted = "", CloudEditSelectionChanged = "s", EmotesLoaded = "", FriendStatusChanged = "s", Idled = "", InstancePinned = "s", InstanceUnpinned = "s", OnTeleport = "", SimulationRadiusChanged = "s", StreamingPinComplete = "s" },
	props = { AccountAge = "number|nr", AgeChecked = "#AgeCheckStatus|w", AppearanceDidLoad = "boolean|swndr", AutoJumpEnabled = "boolean|", CameraMaxZoomDistance = "number|", CameraMinZoomDistance = "number|", CameraMode = "#CameraMode|", CanLoadCharacterAppearance = "boolean|", Character = "@Model|", CharacterAppearance = "string|d", CharacterAppearanceId = "number|", ChatAvailabilityStatus = "string|swn", ChatMode = "#ChatMode|swnr", DataComplexity = "number|ndr", DataComplexityLimit = "number|swnd", DataReady = "boolean|ndr", DevCameraOcclusionMode = "#DevCameraOcclusionMode|", DevComputerCameraMode = "#DevComputerCameraMovementMode|", DevComputerMovementMode = "#DevComputerMovementMode|", DevEnableMouseLock = "boolean|", DevTouchCameraMode = "#DevTouchCameraMovementMode|", DevTouchMovementMode = "#DevTouchMovementMode|", DeviceTrustLevel = "#PlayerDeviceTrustLevel|nr", DisplayName = "string|", FollowUserId = "number|nr", FrustumStreaming = "#FrustumStreamingMode|", GameplayPaused = "boolean|w", Guest = "boolean|swnr", HasRobloxSubscription = "boolean|w", HasVerifiedBadge = "boolean|", HealthDisplayDistance = "number|", InputLatency = "number|sw", LocaleId = "string|nr", MaximumSimulationRadius = "number|swn", MembershipType = "#MembershipType|nr", NameDisplayDistance = "number|", Neutral = "boolean|", OsPlatform = "string|swn", PartyId = "string|wn", PlatformName = "string|sw", Presence = "#PlayerPresence|w", ReplicationFocus = "@Instance|", RespawnLocation = "@SpawnLocation|", SimulationRadius = "number|sw", Team = "@Team|n", TeamColor = "BrickColor|", Teleported = "boolean|swnr", TeleportedIn = "boolean|sw", ThirdPartyTextChatRestrictionStatus = "#ChatRestrictionStatus|swnr", UnfilteredChat = "boolean|swnr", User = "number|w", UserId = "number|", VRDevice = "string|sw", VREnabled = "boolean|swn", VoiceChatVolume = "number|swn", userId = "number|d" },
	defaults = { ClassName = "Player", Name = "Player" },
}
classes.PlayerGui = {
	base = "BasePlayerGui", create = false, service = false,
	methods = { GetTopbarTransparency = "|d", SetTopbarTransparency = "number|d" },
	events = { TopbarTransparencyChangedSignal = "d" },
	props = { CurrentScreenOrientation = "#ScreenOrientation|nr", ScreenOrientation = "#ScreenOrientation|", SelectionImageObject = "@GuiObject|" },
	defaults = { ClassName = "PlayerGui", Name = "PlayerGui" },
}
classes.PlayerScripts = {
	base = "Instance", create = false, service = false,
	methods = { ClearComputerCameraMovementModes = "|", ClearComputerMovementModes = "|", ClearTouchCameraMovementModes = "|", ClearTouchMovementModes = "|", GetRegisteredComputerCameraMovementModes = "|s", GetRegisteredComputerMovementModes = "|s", GetRegisteredTouchCameraMovementModes = "|s", GetRegisteredTouchMovementModes = "|s", RegisterComputerCameraMovementMode = "#ComputerCameraMovementMode|", RegisterComputerMovementMode = "#ComputerMovementMode|", RegisterTouchCameraMovementMode = "#TouchCameraMovementMode|", RegisterTouchMovementMode = "#TouchMovementMode|" },
	events = { ComputerCameraMovementModeRegistered = "s", ComputerMovementModeRegistered = "s", TouchCameraMovementModeRegistered = "s", TouchMovementModeRegistered = "s" },
	defaults = { ClassName = "PlayerScripts", Name = "PlayerScripts" },
}
classes.Players = {
	base = "Instance", create = false, service = true,
	methods = { BanAsync = "Dictionary|y", Chat = "string|s", CreateHumanoidModelFromDescription = "@HumanoidDescription,#HumanoidRigType,#AssetTypeVerification?|yd", CreateHumanoidModelFromDescriptionAsync = "@HumanoidDescription,#HumanoidRigType,#AssetTypeVerification?|y", CreateHumanoidModelFromUserId = "number|yd", CreateHumanoidModelFromUserIdAsync = "number|y", CreateLocalPlayer = "|s", CreateThumbnailPlayer = "|s", GetBanHistoryAsync = "number|y", GetCharacterAppearanceAsync = "number|yd", GetCharacterAppearanceInfoAsync = "number|y", GetFriendsAsync = "number|y", GetHumanoidDescriptionFromOutfitId = "number|yd", GetHumanoidDescriptionFromOutfitIdAsync = "number|y", GetHumanoidDescriptionFromUserId = "number|yd", GetHumanoidDescriptionFromUserIdAsync = "number|y", GetNameFromUserIdAsync = "number|y", GetPlayerByUserId = "number|", GetPlayerFromCharacter = "@Model|", GetPlayers = "|", GetProfileConfigurationFromUserIdAsync = "number|y", GetUserIdFromNameAsync = "string|y", GetUserThumbnailAsync = "number,#ThumbnailType,#ThumbnailSize|y", IsAdPlaying = "|s", ReportAbuse = "@Player,string,string|s", ReportAbuseV3 = "@Player,string|s", ReportAvatarAbuse = "number,Dictionary|s", ReportChatAbuse = "Array,Array,Dictionary|s", ResetLocalPlayer = "|s", SetChatStyle = "#ChatStyle?|s", SetLocalPlayerInfo = "number,string,string,#MembershipType,boolean,boolean?,#AgeCheckStatus?|s", TeamChat = "string|s", UnbanAsync = "Dictionary|y", WhisperChat = "string,@Instance|s", getPlayers = "|d", playerFromCharacter = "@Model|d", players = "|d" },
	events = { AdPlayingChanged = "s", FriendRequestEvent = "s", PlayerAdded = "", PlayerChatted = "s", PlayerConnecting = "s", PlayerDisconnecting = "s", PlayerMembershipChanged = "", PlayerRejoining = "s", PlayerRemoving = "", PromptAgeCheckRequested = "s", UserSubscriptionStatusChanged = "" },
	props = { BanningEnabled = "boolean|", BubbleChat = "boolean|nr", CharacterAutoLoads = "boolean|n", ClassicChat = "boolean|nr", LocalPlayer = "@Player|nr", MaxPlayers = "number|nr", MaxPlayersInternal = "number|sw", NumPlayers = "number|ndr", PreferredPlayers = "number|nr", PreferredPlayersInternal = "number|sw", RespawnTime = "number|", UseStrafingAnimations = "boolean|", localPlayer = "@Player|ndr", numPlayers = "number|ndr" },
	defaults = { BanningEnabled = "true", CharacterAutoLoads = "true", ClassName = "Players", MaxPlayers = "12", Name = "Players", PreferredPlayers = "0", RespawnTime = "5", Sandboxed = "false", SourceAssetId = "-1", UseStrafingAnimations = "false" },
}
classes.PointLight = {
	base = "Light", create = true, service = false,
	props = { Range = "number|" },
	defaults = { Brightness = "1", ClassName = "PointLight", Color = "1,1,1", Enabled = "true", Name = "PointLight", Range = "8", Sandboxed = "false", Shadows = "false", SourceAssetId = "-1" },
}
classes.PolicyService = {
	base = "Instance", create = false, service = true,
	methods = { CanViewBrandProjectAsync = "@Player,string|y", GetPolicyInfoForPlayerAsync = "@Instance|y", GetPolicyInfoForServerRobloxOnlyAsync = "|sy" },
	props = { IsLuobuServer = "#TriStateBoolean|sw", LuobuWhitelisted = "#TriStateBoolean|sw" },
	defaults = { ClassName = "PolicyService", Name = "PolicyService" },
}
classes.Pose = {
	base = "PoseBase", create = true, service = false,
	methods = { AddSubPose = "@Instance|", GetSubPoses = "|", RemoveSubPose = "@Instance|" },
	props = { CFrame = "CFrame|", MaskWeight = "number|nd" },
	defaults = { CFrame = "0,0,0,1,0,0,0,1,0,0,0,1", ClassName = "Pose", EasingDirection = "In", EasingStyle = "Linear", Name = "Pose", Sandboxed = "false", SourceAssetId = "-1", Weight = "1" },
}
classes.PoseBase = {
	base = "Instance", create = false, service = false,
	props = { EasingDirection = "#PoseEasingDirection|", EasingStyle = "#PoseEasingStyle|", Weight = "number|" },
	defaults = { ClassName = "PoseBase", Name = "PoseBase" },
}
classes.PostEffect = {
	base = "Instance", create = false, service = false,
	props = { Enabled = "boolean|" },
	defaults = { ClassName = "PostEffect", Name = "PostEffect" },
}
classes.PrismaticConstraint = {
	base = "SlidingBallConstraint", create = true, service = false,
	defaults = { ActuatorType = "None", ClassName = "PrismaticConstraint", Color = "1009", Enabled = "true", LimitsEnabled = "false", LinearResponsiveness = "45", LowerLimit = "0", MotorMaxAcceleration = "inf", MotorMaxForce = "0", Name = "PrismaticConstraint", Restitution = "0", Sandboxed = "false", ServoMaxForce = "0", Size = "0.15", SoftlockServoUponReachingTarget = "false", SourceAssetId = "-1", Speed = "0", TargetPosition = "0", UpperLimit = "5", Velocity = "0", Visible = "false" },
}
classes.ProximityPrompt = {
	base = "Instance", create = true, service = false,
	methods = { InputHoldBegin = "|", InputHoldEnd = "|" },
	events = { IndicatorHidden = "", IndicatorShown = "", PromptButtonHoldBegan = "", PromptButtonHoldEnded = "", PromptHidden = "", PromptShown = "", TriggerEnded = "", Triggered = "" },
	props = { ActionText = "string|", AutoLocalize = "boolean|", ClickablePrompt = "boolean|", CollisionGroup = "string|", Enabled = "boolean|", Exclusivity = "#ProximityPromptExclusivity|", GamepadKeyCode = "#KeyCode|", HoldDuration = "number|", KeyboardKeyCode = "#KeyCode|", MaxActivationDistance = "number|", MaxIndicatorDistance = "number|", ObjectText = "string|", RequiresLineOfSight = "boolean|", RootLocalizationTable = "@LocalizationTable|", Style = "#ProximityPromptStyle|", UIOffset = "Vector2|" },
	defaults = { ActionText = "Interact", AutoLocalize = "true", ClassName = "ProximityPrompt", ClickablePrompt = "true", Enabled = "true", Exclusivity = "OnePerButton", GamepadKeyCode = "ButtonX", HoldDuration = "0", KeyboardKeyCode = "E", MaxActivationDistance = "10", MaxIndicatorDistance = "0", Name = "ProximityPrompt", ObjectText = "", RequiresLineOfSight = "true", Sandboxed = "false", SourceAssetId = "-1", Style = "Default", UIOffset = "0,0" },
}
classes.ProximityPromptService = {
	base = "Instance", create = true, service = true,
	events = { IndicatorHidden = "", IndicatorShown = "", PromptButtonHoldBegan = "", PromptButtonHoldEnded = "", PromptHidden = "", PromptShown = "", PromptTriggerEnded = "", PromptTriggered = "" },
	props = { Enabled = "boolean|", MaxIndicatorsVisible = "number|", MaxPromptsVisible = "number|" },
	defaults = { ClassName = "ProximityPromptService", Enabled = "true", MaxIndicatorsVisible = "16", MaxPromptsVisible = "16", Name = "ProximityPromptService", Sandboxed = "false", SourceAssetId = "-1" },
}
classes.RayValue = {
	base = "ValueBase", create = true, service = false,
	events = { Changed = "", changed = "d" },
	props = { Value = "Ray|" },
	defaults = { ClassName = "RayValue", Name = "RayValue", Sandboxed = "false", SourceAssetId = "-1" },
}
classes.RemoteEvent = {
	base = "BaseRemoteEvent", create = true, service = false,
	methods = { FireAllClients = "Tuple|", FireClient = "@Player,Tuple|", FireServer = "Tuple|" },
	events = { OnClientEvent = "", OnServerEvent = "" },
	defaults = { ClassName = "RemoteEvent", Name = "RemoteEvent", Sandboxed = "false", SourceAssetId = "-1" },
}
classes.RemoteFunction = {
	base = "Instance", create = true, service = false,
	callbacks = { OnClientInvoke = "", OnServerInvoke = "" },
	methods = { InvokeClient = "@Player,Tuple|y", InvokeServer = "Tuple|y" },
	defaults = { ClassName = "RemoteFunction", Name = "RemoteFunction", Sandboxed = "false", SourceAssetId = "-1" },
}
classes.ReplicatedFirst = {
	base = "Instance", create = false, service = true,
	methods = { IsDefaultLoadingGuiRemoved = "|s", IsFinishedReplicating = "|s", RemoveDefaultLoadingScreen = "|", SetDefaultLoadingGuiRemoved = "|s" },
	events = { DefaultLoadingGuiRemoved = "s", FinishedReplicating = "s", RemoveDefaultLoadingGuiSignal = "s" },
	defaults = { ClassName = "ReplicatedFirst", Name = "ReplicatedFirst", Sandboxed = "false", SourceAssetId = "-1" },
}
classes.ReplicatedStorage = {
	base = "Instance", create = false, service = true,
	defaults = { ClassName = "ReplicatedStorage", Name = "ReplicatedStorage", Sandboxed = "false", SourceAssetId = "-1" },
}
classes.ReverbSoundEffect = {
	base = "SoundEffect", create = true, service = false,
	props = { DecayTime = "number|", Density = "number|", Diffusion = "number|", DryLevel = "number|", WetLevel = "number|" },
	defaults = { ClassName = "ReverbSoundEffect", DecayTime = "1.5", Density = "1", Diffusion = "1", DryLevel = "-6", Enabled = "true", Name = "ReverbSoundEffect", Priority = "0", Sandboxed = "false", SourceAssetId = "-1", WetLevel = "0" },
}
classes.RigidConstraint = {
	base = "Constraint", create = true, service = false,
	props = { EnableSkinning = "boolean|sw" },
	defaults = { ClassName = "RigidConstraint", Color = "194", Enabled = "true", Name = "RigidConstraint", Sandboxed = "false", SourceAssetId = "-1", Visible = "false" },
}
classes.RocketPropulsion = {
	base = "BodyMover", create = true, service = false,
	methods = { Abort = "|", Fire = "|", fire = "|d" },
	events = { ReachedTarget = "" },
	props = { CartoonFactor = "number|", MaxSpeed = "number|", MaxThrust = "number|", MaxTorque = "Vector3|", Target = "@BasePart|", TargetOffset = "Vector3|", TargetRadius = "number|", ThrustD = "number|", ThrustP = "number|", TurnD = "number|", TurnP = "number|" },
	defaults = { CartoonFactor = "0.7", ClassName = "RocketPropulsion", MaxSpeed = "30", MaxThrust = "4000", MaxTorque = "400000,400000,0", Name = "RocketPropulsion", Sandboxed = "false", SourceAssetId = "-1", TargetOffset = "0,0,0", TargetRadius = "4", ThrustD = "0.001", ThrustP = "5", TurnD = "500", TurnP = "3000" },
}
classes.RodConstraint = {
	base = "Constraint", create = true, service = false,
	props = { CurrentDistance = "number|nr", Length = "number|", LimitAngle0 = "number|", LimitAngle1 = "number|", LimitsEnabled = "boolean|", Thickness = "number|" },
	defaults = { ClassName = "RodConstraint", Color = "26", Enabled = "true", Length = "5", LimitAngle0 = "90", LimitAngle1 = "90", LimitsEnabled = "false", Name = "RodConstraint", Sandboxed = "false", SourceAssetId = "-1", Thickness = "0.1", Visible = "false" },
}
classes.RopeConstraint = {
	base = "Constraint", create = true, service = false,
	props = { CurrentDistance = "number|nr", Length = "number|", Restitution = "number|", Thickness = "number|", WinchEnabled = "boolean|", WinchForce = "number|", WinchResponsiveness = "number|", WinchSpeed = "number|", WinchTarget = "number|" },
	defaults = { ClassName = "RopeConstraint", Color = "25", Enabled = "true", Length = "5", Name = "RopeConstraint", Restitution = "0", Sandboxed = "false", SourceAssetId = "-1", Thickness = "0.1", Visible = "false", WinchEnabled = "false", WinchForce = "10000", WinchResponsiveness = "45", WinchSpeed = "2", WinchTarget = "5" },
}
classes.RunService = {
	base = "Instance", create = false, service = true,
	methods = { BindToAnimation = "Function,#StepFrequency?,number?|", BindToAnimationParallel = "Function,#StepFrequency?,number?|", BindToRenderStep = "string,number,Function|", BindToSimulation = "Function,#StepFrequency?,number?|", BindToSimulationParallel = "Function,#StepFrequency?,number?|", GetControlAndVariantRolloutFlags = "|s", GetCoreScriptVersion = "|s", GetPhysicsStepId = "|s", GetPredictionStatus = "@Instance|", GetRobloxArchitecture = "|s", GetRobloxClientChannel = "|s", GetRobloxClientIxpEnrolledExperiments = "|s", GetRobloxGuiFocused = "|s", GetRobloxVersion = "|s", GetTotalScriptPlusExecutionTime = "|s", IsClient = "|", IsEdit = "|", IsResimulating = "|", IsRunMode = "|", IsRunning = "|", IsServer = "|", IsStudio = "|", IsTeamCreateViewer = "|s", IsTeamTest = "|s", Pause = "|s", Reset = "|sd", Run = "|s", Set3dRenderingEnabled = "boolean|s", SetPredictionMode = "@Instance,#PredictionMode|", SetRobloxGuiFocused = "boolean|s", Stop = "|s", UnbindFromRenderStep = "string|", getThrottleFramerateEnabled = "|s", setThrottleFramerateEnabled = "boolean|s" },
	events = { Heartbeat = "", Misprediction = "", PostSimulation = "", PreAnimation = "", PreRender = "", PreSimulation = "", RenderStepped = "", RobloxGuiFocusedChanged = "s", Rollback = "", Stepped = "" },
	props = { ClientGitHash = "string|swnr", FrameNumber = "number|nr", RunState = "#RunState|wn" },
	defaults = { ClassName = "RunService", Name = "RunService" },
}
classes.ScreenGui = {
	base = "LayerCollector", create = true, service = false,
	props = { ClipToDeviceSafeArea = "boolean|", DisplayOrder = "number|", IgnoreGuiInset = "boolean|n", IgnoresTitleBarReservation = "boolean|sw", OnTopOfCoreBlur = "boolean|sw", SafeAreaCompatibility = "#SafeAreaCompatibility|", ScreenInsets = "#ScreenInsets|" },
	defaults = { AutoLocalize = "true", ClassName = "ScreenGui", ClipToDeviceSafeArea = "true", DisplayOrder = "0", Enabled = "true", Name = "ScreenGui", ResetOnSpawn = "true", SafeAreaCompatibility = "FullscreenExtension", Sandboxed = "false", ScreenInsets = "CoreUISafeInsets", SelectionBehaviorDown = "Escape", SelectionBehaviorLeft = "Escape", SelectionBehaviorRight = "Escape", SelectionBehaviorUp = "Escape", SelectionGroup = "false", SourceAssetId = "-1", ZIndexBehavior = "Global" },
}
classes.Script = {
	base = "BaseScript", create = true, service = false,
	methods = { GetHash = "|s" },
	props = { Source = "ProtectedString|" },
	defaults = { ClassName = "Script", Disabled = "false", LinkedSource = "", Name = "Script", RunContext = "Legacy", Sandboxed = "false", Source = "", SourceAssetId = "-1" },
}
classes.ScrollingFrame = {
	base = "GuiObject", create = true, service = false,
	methods = { ClearInertialScrolling = "|s", GetSampledInertialVelocity = "|s", GetScrollVelocity = "|", ResetScrollVelocity = "|", ScrollToTop = "|s" },
	props = { AbsoluteCanvasSize = "Vector2|nr", AbsoluteWindowSize = "Vector2|nr", AutomaticCanvasSize = "#AutomaticSize|", BottomImage = "ContentId|", BottomImageContent = "Content|", CanvasPosition = "Vector2|", CanvasSize = "UDim2|", DraggingScrollBar = "#DraggingScrollBar|swnr", ElasticBehavior = "#ElasticBehavior|", HorizontalBarRect = "Rect|swnr", HorizontalScrollBarInset = "#ScrollBarInset|", MaxCanvasPosition = "Vector2|swnr", MidImage = "ContentId|", MidImageContent = "Content|", ScrollBarImageColor3 = "Color3|", ScrollBarImageTransparency = "number|", ScrollBarThickness = "number|", ScrollRate = "number|swn", ScrollVelocity = "Vector2|swn", ScrollingDirection = "#ScrollingDirection|", ScrollingEnabled = "boolean|", SmoothScroll = "boolean|swn", TopImage = "ContentId|", TopImageContent = "Content|", VerticalBarRect = "Rect|swnr", VerticalScrollBarInset = "#ScrollBarInset|", VerticalScrollBarPosition = "#VerticalScrollBarPosition|" },
	defaults = { Active = "false", AnchorPoint = "0,0", AutoLocalize = "true", AutomaticCanvasSize = "None", AutomaticSize = "None", BackgroundColor3 = "0.639216,0.635294,0.647059", BackgroundTransparency = "0", BorderColor3 = "0.105882,0.164706,0.207843", BorderMode = "Outline", BorderSizePixel = "1", CanvasPosition = "0,0", CanvasSize = "0,0,2,0", ClassName = "ScrollingFrame", ClipsDescendants = "true", Draggable = "false", ElasticBehavior = "WhenScrollable", HorizontalScrollBarInset = "None", Interactable = "true", LayoutOrder = "0", Name = "ScrollingFrame", Position = "0,0,0,0", Rotation = "0", Sandboxed = "false", ScrollBarImageColor3 = "1,1,1", ScrollBarImageTransparency = "0", ScrollBarThickness = "12", ScrollingDirection = "XY", ScrollingEnabled = "true", Selectable = "true", SelectionBehaviorDown = "Escape", SelectionBehaviorLeft = "Escape", SelectionBehaviorRight = "Escape", SelectionBehaviorUp = "Escape", SelectionGroup = "true", SelectionOrder = "0", Size = "0,0,0,0", SizeConstraint = "RelativeXY", SourceAssetId = "-1", VerticalScrollBarInset = "None", VerticalScrollBarPosition = "Right", Visible = "true", ZIndex = "1" },
}
classes.Seat = {
	base = "Part", create = true, service = false,
	methods = { Sit = "@Instance|" },
	props = { Disabled = "boolean|", Occupant = "@Humanoid|nr" },
	defaults = { ClassName = "Seat", Disabled = "false", Name = "Seat" },
}
classes.SelectionBox = {
	base = "InstanceAdornment", create = true, service = false,
	props = { LineThickness = "number|", StudioSelectionBox = "boolean|sw", SurfaceColor = "BrickColor|nd", SurfaceColor3 = "Color3|", SurfaceTransparency = "number|" },
	defaults = { ClassName = "SelectionBox", Color3 = "0.0509804,0.411765,0.67451", LineThickness = "0.15", Name = "SelectionBox", Sandboxed = "false", SourceAssetId = "-1", StudioSelectionBox = "false", SurfaceColor3 = "0.0509804,0.411765,0.67451", SurfaceTransparency = "1", Transparency = "0", Visible = "true" },
}
classes.SelectionSphere = {
	base = "PVAdornment", create = true, service = false,
	props = { SurfaceColor = "BrickColor|nd", SurfaceColor3 = "Color3|", SurfaceTransparency = "number|" },
	defaults = { ClassName = "SelectionSphere", Color3 = "0.0509804,0.411765,0.67451", Name = "SelectionSphere", Sandboxed = "false", SourceAssetId = "-1", SurfaceColor3 = "0.0509804,0.411765,0.67451", SurfaceTransparency = "1", Transparency = "0", Visible = "true" },
}
classes.ServerScriptService = {
	base = "Instance", create = false, service = true,
	props = { LoadStringEnabled = "boolean|nx" },
	defaults = { ClassName = "ServerScriptService", LoadStringEnabled = "false", Name = "ServerScriptService", Sandboxed = "false", SourceAssetId = "-1" },
}
classes.ServerStorage = {
	base = "Instance", create = false, service = true,
	defaults = { ClassName = "ServerStorage", Name = "ServerStorage", Sandboxed = "false", SourceAssetId = "-1" },
}
classes.ServiceProvider = {
	base = "Instance", create = false, service = false,
	methods = { FindService = "string|", GetService = "string|", getService = "string|d", service = "string|d" },
	events = { Close = "", CloseLate = "s", ServiceAdded = "", ServiceRemoving = "" },
	defaults = { ClassName = "ServiceProvider", Name = "ServiceProvider" },
}
classes.Shirt = {
	base = "Clothing", create = true, service = false,
	props = { ShirtTemplate = "ContentId|", ShirtTemplateContent = "Content|" },
	defaults = { ClassName = "Shirt", Color3 = "1,1,1", Name = "Shirt", Sandboxed = "false", ShirtTemplate = "", SourceAssetId = "-1" },
}
classes.ShirtGraphic = {
	base = "CharacterAppearance", create = true, service = false,
	props = { Color3 = "Color3|", Graphic = "ContentId|", TextureContent = "Content|" },
	defaults = { ClassName = "ShirtGraphic", Color3 = "1,1,1", Graphic = "", Name = "ShirtGraphic", Sandboxed = "false", SourceAssetId = "-1" },
}
classes.Sky = {
	base = "Instance", create = true, service = false,
	props = { CelestialBodiesShown = "boolean|", MoonAngularSize = "number|", MoonTextureContent = "Content|", MoonTextureId = "ContentId|", SkyboxBackContent = "Content|", SkyboxBk = "ContentId|", SkyboxDn = "ContentId|", SkyboxDownContent = "Content|", SkyboxFrontContent = "Content|", SkyboxFt = "ContentId|", SkyboxLeftContent = "Content|", SkyboxLf = "ContentId|", SkyboxOrientation = "Vector3|", SkyboxRightContent = "Content|", SkyboxRt = "ContentId|", SkyboxUp = "ContentId|", SkyboxUpContent = "Content|", StarCount = "number|", SunAngularSize = "number|", SunTextureContent = "Content|", SunTextureId = "ContentId|" },
	defaults = { CelestialBodiesShown = "true", ClassName = "Sky", MoonAngularSize = "11", MoonTextureId = "rbxasset://sky/moon.jpg", Name = "Sky", Sandboxed = "false", SkyboxBk = "rbxasset://textures/sky/sky512_bk.tex", SkyboxDn = "rbxasset://textures/sky/sky512_dn.tex", SkyboxFt = "rbxasset://textures/sky/sky512_ft.tex", SkyboxLf = "rbxasset://textures/sky/sky512_lf.tex", SkyboxOrientation = "0,0,0", SkyboxRt = "rbxasset://textures/sky/sky512_rt.tex", SkyboxUp = "rbxasset://textures/sky/sky512_up.tex", SourceAssetId = "-1", StarCount = "3000", SunAngularSize = "21", SunTextureId = "rbxasset://sky/sun.jpg" },
}
classes.SlidingBallConstraint = {
	base = "Constraint", create = false, service = false,
	props = { ActuatorType = "#ActuatorType|", CurrentPosition = "number|nr", LimitsEnabled = "boolean|", LinearResponsiveness = "number|", LowerLimit = "number|", MotorMaxAcceleration = "number|", MotorMaxForce = "number|", Restitution = "number|", ServoMaxForce = "number|", Size = "number|", SoftlockServoUponReachingTarget = "boolean|d", Speed = "number|", TargetPosition = "number|", UpperLimit = "number|", Velocity = "number|" },
	defaults = { ClassName = "SlidingBallConstraint", Name = "SlidingBallConstraint" },
}
classes.Smoke = {
	base = "Instance", create = true, service = false,
	methods = { FastForward = "number|s" },
	props = { Color = "Color3|", Enabled = "boolean|", LocalTransparencyModifier = "number|n", Opacity = "number|n", RiseVelocity = "number|n", Size = "number|n", TimeScale = "number|" },
	defaults = { ClassName = "Smoke", Color = "1,1,1", Enabled = "true", Name = "Smoke", Opacity = "0.5", RiseVelocity = "1", Sandboxed = "false", Size = "1", SourceAssetId = "-1", TimeScale = "1" },
}
classes.Snap = {
	base = "JointInstance", create = true, service = false,
	defaults = { C0 = "0,0,0,1,0,0,0,1,0,0,0,1", C1 = "0,0,0,1,0,0,0,1,0,0,0,1", ClassName = "Snap", Enabled = "true", Name = "Snap", Sandboxed = "false", SourceAssetId = "-1" },
}
classes.SocialService = {
	base = "Instance", create = false, service = true,
	callbacks = { OnCallInviteInvoked = "d" },
	methods = { CanSendCallInviteAsync = "@Instance|yd", CanSendGameInviteAsync = "@Instance,number?|y", GetEventRsvpStatusAsync = "string|y", GetExperienceEventAsync = "string|y", GetPartyAsync = "string|y", GetPlayersByPartyId = "string|", GetUpcomingExperienceEventsAsync = "|y", HideSelfView = "|", InvokeGameInvitePromptClosed = "@Instance,Array|s", InvokeIrisInvite = "@Instance,string,Array|s", InvokeIrisInvitePromptClosed = "@Instance|s", InvokeShareSheetClosed = "|s", PromptFeedbackSubmissionAsync = "Dictionary?|y", PromptGameInvite = "@Instance,@Instance?|", PromptLinkSharing = "@Player,Dictionary?|yd", PromptLinkSharingAsync = "@Player,Dictionary?|y", PromptPhoneBook = "@Instance,string|d", PromptRateExperienceAsync = "|y", PromptRsvpToEventAsync = "string|y", PromptRsvpToEventCompleted = "string,boolean,#RsvpStatus,#RsvpStatus?|s", RateExperiencePromptCompleted = "#ExperienceRatingResult|s", ShowSelfView = "#SelfViewPosition?|", SignalFeedbackSubmissionCompleted = "string,Dictionary?|s", SignalFeedbackSubmissionPermissionDenied = "|s", UpdatePlayerPartyData = "string|s" },
	events = { CallInviteStateChanged = "d", GameInvitePromptClosed = "", OpenShareSheetWithLink = "s", PhoneBookPromptClosed = "d", PlayerPartyDataChanged = "s", PromptInviteRequested = "s", PromptIrisInviteRequested = "s", SelfViewHidden = "s", SelfViewVisible = "s", ShareSheetClosed = "", ShowPromptFeedbackSubmission = "s", ShowPromptFeedbackUnavailable = "s", ShowPromptRsvpToEvent = "s", ShowRateExperiencePrompt = "s" },
	defaults = { ClassName = "SocialService", Name = "SocialService" },
}
classes.Sound = {
	base = "Instance", create = true, service = false,
	methods = { GetPlaybackState = "|s", GetUnderlyingAudioPlayer = "|s", GetWorldCFrame = "|s", Pause = "|", Play = "|", Resume = "|", Stop = "|", pause = "|d", play = "|d", stop = "|d" },
	events = { DidLoop = "", Ended = "", Loaded = "", Paused = "", Played = "", Resumed = "", Stopped = "" },
	props = { AcousticSimulationEnabled = "boolean|", AssetRepresentation = "#AssetRepresentation|swn", AudioContent = "Content|", ChannelCount = "number|swnr", EmitterSize = "number|d", IsLoaded = "boolean|nr", IsPaused = "boolean|nr", IsPlaying = "boolean|nr", IsSpatial = "boolean|swnr", LoopRegion = "NumberRange|", Looped = "boolean|", MaxDistance = "number|d", MinDistance = "number|d", Pitch = "number|d", PlayOnRemove = "boolean|", PlaybackLoudness = "number|nr", PlaybackRegion = "NumberRange|", PlaybackRegionsEnabled = "boolean|", PlaybackSpeed = "number|n", Playing = "boolean|n", RollOffGain = "number|swnr", RollOffMaxDistance = "number|", RollOffMinDistance = "number|", RollOffMode = "#RollOffMode|", SoundGroup = "@SoundGroup|", SoundId = "ContentId|", TimeLength = "number|nr", TimePosition = "number|n", UsageContextPermission = "#UsageContext|swn", Volume = "number|", isPlaying = "boolean|ndr" },
	defaults = { ClassName = "Sound", LoopRegion = "0,60000", Looped = "false", Name = "Sound", PlayOnRemove = "false", PlaybackRegion = "0,60000", PlaybackRegionsEnabled = "false", PlaybackSpeed = "1", Playing = "false", RollOffMaxDistance = "10000", RollOffMinDistance = "10", RollOffMode = "Inverse", Sandboxed = "false", SourceAssetId = "-1", TimePosition = "0", Volume = "0.5" },
}
classes.SoundEffect = {
	base = "Instance", create = false, service = false,
	props = { Enabled = "boolean|", Priority = "number|" },
	defaults = { ClassName = "SoundEffect", Name = "SoundEffect" },
}
classes.SoundGroup = {
	base = "Instance", create = true, service = false,
	props = { Volume = "number|" },
	defaults = { ClassName = "SoundGroup", Name = "SoundGroup", Sandboxed = "false", SourceAssetId = "-1", Volume = "0.5" },
}
classes.SoundService = {
	base = "Instance", create = false, service = true,
	methods = { BeginRecording = "|s", DebugClearDetachedPlaybacks = "|s", EnableDetachedPlaybackMetadata = "|s", EndRecording = "|sy", GetAudioApiByDefault = "|s", GetAudioInstances = "|s", GetDetachedPlaybackData = "|s", GetInputDevice = "|", GetInputDevices = "|s", GetListener = "|", GetListenerWorldCFrame = "|s", GetMixerTime = "|", GetOutputDevice = "|s", GetOutputDevices = "|s", GetPeakLevel = "|s", GetRecordingDevices = "|sy", GetSoundMemoryData = "|s", InsertAsset = "ContentId,string,boolean?|s", OpenAttenuationCurveEditor = "Instances|s", OpenDirectionalCurveEditor = "Instances|s", PlayLocalSound = "@Instance|", SetAudioApiByDefault = "boolean|s", SetInputDevice = "Variant,string|", SetListener = "#ListenerType,Tuple|", SetOutputDevice = "string,string|s", SetRecordingDevice = "number|s", SetSoundEnabled = "boolean|s" },
	events = { AudioDeviceInputAdded = "s", AudioInstanceAdded = "s", DeviceListChanged = "s", OpenAttenuationCurveEditorSignal = "s", OpenAudioCompressorEditorSignal = "s", OpenAudioEqualizerEditorSignal = "s", OpenDirectionalCurveEditorSignal = "s" },
	props = { AcousticSimulationEnabled = "boolean|", AmbientReverb = "#ReverbType|", AudioApiByDefault = "#RolloutState|sw", CharacterSoundsUseNewApi = "#RolloutState|w", DefaultListenerLocation = "#ListenerLocation|", DiffractionEnabled = "boolean|", DistanceFactor = "number|", DopplerScale = "number|", IsNewExpForAudioApiByDefault = "boolean|sw", ListenerCFrame = "CFrame|", ListenerObject = "@Instance|", ListenerType = "#ListenerType|", OcclusionEnabled = "boolean|", RespectFilteringEnabled = "boolean|", ReverbEnabled = "boolean|", RolloffScale = "number|", VolumetricAudio = "#VolumetricAudio|x" },
	defaults = { AcousticSimulationEnabled = "false", AmbientReverb = "NoReverb", AudioApiByDefault = "Default", CharacterSoundsUseNewApi = "Default", ClassName = "SoundService", DefaultListenerLocation = "Default", DistanceFactor = "3.33", DopplerScale = "1", IsNewExpForAudioApiByDefault = "false", Name = "SoundService", RespectFilteringEnabled = "false", RolloffScale = "1", Sandboxed = "false", SourceAssetId = "-1", VolumetricAudio = "Automatic" },
}
classes.Sparkles = {
	base = "Instance", create = true, service = false,
	methods = { FastForward = "number|s" },
	props = { Color = "Color3|n", Enabled = "boolean|", LocalTransparencyModifier = "number|n", SparkleColor = "Color3|", TimeScale = "number|" },
	defaults = { ClassName = "Sparkles", Enabled = "true", Name = "Sparkles", Sandboxed = "false", SourceAssetId = "-1", SparkleColor = "0.564706,0.0980392,1", TimeScale = "1" },
}
classes.SpawnLocation = {
	base = "Part", create = true, service = false,
	props = { AllowTeamChangeOnTouch = "boolean|", Duration = "number|", Enabled = "boolean|", Neutral = "boolean|", TeamColor = "BrickColor|" },
	defaults = { AllowTeamChangeOnTouch = "false", ClassName = "SpawnLocation", Duration = "10", Enabled = "true", Name = "SpawnLocation", Neutral = "true", TeamColor = "194" },
}
classes.SpecialMesh = {
	base = "FileMesh", create = true, service = false,
	props = { MeshType = "#MeshType|" },
	defaults = { ClassName = "SpecialMesh", MeshType = "Head", Name = "SpecialMesh" },
}
classes.SphereHandleAdornment = {
	base = "HandleAdornment", create = true, service = false,
	props = { DoubleSided = "boolean|", Radius = "number|", Shading = "#AdornShading|" },
	defaults = { AdornCullingMode = "Automatic", AlwaysOnTop = "false", CFrame = "0,0,0,1,0,0,0,1,0,0,0,1", ClassName = "SphereHandleAdornment", Color3 = "0.0509804,0.411765,0.67451", Name = "SphereHandleAdornment", Radius = "1", Sandboxed = "false", Shading = "Default", SizeRelativeOffset = "0,0,0", SourceAssetId = "-1", Transparency = "0", Visible = "true", ZIndex = "-1" },
}
classes.SpotLight = {
	base = "Light", create = true, service = false,
	props = { Angle = "number|", Face = "#NormalId|", Range = "number|" },
	defaults = { Angle = "90", Brightness = "1", ClassName = "SpotLight", Color = "1,1,1", Enabled = "true", Face = "Front", Name = "SpotLight", Range = "16", Sandboxed = "false", Shadows = "false", SourceAssetId = "-1" },
}
classes.SpringConstraint = {
	base = "Constraint", create = true, service = false,
	props = { Coils = "number|", CurrentLength = "number|nr", Damping = "number|", FreeLength = "number|", LimitsEnabled = "boolean|", MaxForce = "number|", MaxLength = "number|", MinLength = "number|", Radius = "number|", Stiffness = "number|", Thickness = "number|" },
	defaults = { ClassName = "SpringConstraint", Coils = "3", Color = "200", Damping = "0", Enabled = "true", FreeLength = "1", LimitsEnabled = "false", MaxForce = "inf", MaxLength = "5", MinLength = "0", Name = "SpringConstraint", Radius = "0.4", Sandboxed = "false", SourceAssetId = "-1", Stiffness = "0", Thickness = "0.1", Visible = "false" },
}
classes.StarterCharacterScripts = {
	base = "StarterPlayerScripts", create = false, service = false,
	defaults = { ClassName = "StarterCharacterScripts", Name = "StarterCharacterScripts" },
}
classes.StarterGear = {
	base = "Instance", create = true, service = false,
	props = { Loaded = "boolean|nr" },
	defaults = { ClassName = "StarterGear", Name = "StarterGear", Sandboxed = "false", SourceAssetId = "-1" },
}
classes.StarterGui = {
	base = "BasePlayerGui", create = false, service = true,
	methods = { GetCore = "string|y", GetCoreGuiEnabled = "#CoreGuiType|", RegisterGetCore = "string,Function|s", RegisterSetCore = "string,Function|s", SetCore = "string,Variant|", SetCoreGuiEnabled = "#CoreGuiType,boolean|" },
	events = { CoreGuiChangedSignal = "s" },
	props = { ClipsDescendantsSupportsRotation = "#RolloutState|x", InteractionMode = "#UIInteractionMode|", ProcessUserInput = "boolean|swn", ResetPlayerGuiOnSpawn = "boolean|d", RtlTextSupport = "#RtlTextSupport|x", ScreenOrientation = "#ScreenOrientation|", ShowDevelopmentGui = "boolean|", StudioDefaultStyleSheet = "@StyleSheet|sw", StudioInsertWidgetLayerCollectorAutoLinkStyleSheet = "@StyleSheet|sw", VirtualCursorMode = "#VirtualCursorMode|" },
	defaults = { ClassName = "StarterGui", Name = "StarterGui", ResetPlayerGuiOnSpawn = "true", RtlTextSupport = "Default", Sandboxed = "false", ScreenOrientation = "LandscapeSensor", ShowDevelopmentGui = "true", SourceAssetId = "-1", VirtualCursorMode = "Default" },
}
classes.StarterPack = {
	base = "Instance", create = false, service = true,
	defaults = { ClassName = "StarterPack", Name = "StarterPack", Sandboxed = "false", SourceAssetId = "-1" },
}
classes.StarterPlayer = {
	base = "Instance", create = false, service = true,
	methods = { ClearDefaults = "|s", GetLoadCharacterLayeredClothing = "|", SetLoadCharacterLayeredClothing = "#LoadCharacterLayeredClothing|" },
	props = { AllowCustomAnimations = "boolean|w", AutoJumpEnabled = "boolean|", AvatarJointUpgrade = "#RolloutState|swn", CameraMaxZoomDistance = "number|", CameraMinZoomDistance = "number|", CameraMode = "#CameraMode|", CharacterBreakJointsOnDeath = "boolean|", CharacterJumpHeight = "number|", CharacterJumpPower = "number|", CharacterMaxSlopeAngle = "number|", CharacterUseJumpPower = "boolean|", CharacterWalkSpeed = "number|", ClassicDeath = "boolean|", CreateDefaultPlayerModule = "boolean|", DevCameraOcclusionMode = "#DevCameraOcclusionMode|", DevComputerCameraMovementMode = "#DevComputerCameraMovementMode|", DevComputerMovementMode = "#DevComputerMovementMode|", DevTouchCameraMovementMode = "#DevTouchCameraMovementMode|", DevTouchMovementMode = "#DevTouchMovementMode|", EnableDynamicHeads = "#LoadDynamicHeads|x", EnableMouseLockOption = "boolean|", GameSettingsAvatar = "#GameAvatarType|sw", GameSettingsR15Collision = "#R15CollisionType|swn", HealthDisplayDistance = "number|", LoadCharacterAppearance = "boolean|", LuaCharacterController = "#CharacterControlMode|", NameDisplayDistance = "number|", PlaceAvatarRules = "@Instance|", PlayerModuleStatus = "number|sw", UseImprovedCharacterEvents = "#RolloutState|swx", UserEmotesEnabled = "boolean|", ["LoadCharacterLayeredClothing "] = "#LoadCharacterLayeredClothing|nx" },
	defaults = { AllowCustomAnimations = "true", AutoJumpEnabled = "true", CameraMaxZoomDistance = "400", CameraMinZoomDistance = "0.5", CameraMode = "Classic", CharacterJumpHeight = "7.2", CharacterJumpPower = "50", CharacterMaxSlopeAngle = "89", CharacterUseJumpPower = "true", CharacterWalkSpeed = "16", ClassName = "StarterPlayer", ClassicDeath = "true", DevCameraOcclusionMode = "Zoom", DevComputerCameraMovementMode = "UserChoice", DevComputerMovementMode = "UserChoice", DevTouchCameraMovementMode = "UserChoice", DevTouchMovementMode = "UserChoice", EnableDynamicHeads = "Default", EnableMouseLockOption = "true", GameSettingsAvatar = "R15", GameSettingsR15Collision = "OuterBox", HealthDisplayDistance = "100", LoadCharacterAppearance = "true", LuaCharacterController = "Default", Name = "StarterPlayer", NameDisplayDistance = "100", Sandboxed = "false", SourceAssetId = "-1", UserEmotesEnabled = "true" },
}
classes.StarterPlayerScripts = {
	base = "Instance", create = false, service = false,
	defaults = { ClassName = "StarterPlayerScripts", Name = "StarterPlayerScripts", Sandboxed = "false", SourceAssetId = "-1" },
}
classes.Stats = {
	base = "Instance", create = false, service = true,
	methods = { GetBrowserTrackerId = "|s", GetHarmonyQualityLevel = "|", GetMemoryCategoryNames = "|", GetMemoryUsageMbAllCategories = "|", GetMemoryUsageMbAllCategoriesFiltered = "number,number|", GetMemoryUsageMbFiltered = "number,number|", GetMemoryUsageMbForTag = "#DeveloperMemoryTag|", GetPaginatedMemoryByTexture = "#TextureQueryType,number,number|sy", GetTotalMemoryUsageMb = "|", ResetHarmonyMemoryTarget = "|", SetHarmonyMemoryTarget = "number|" },
	props = { ContactsCount = "number|nr", DataReceiveKbps = "number|nr", DataSendKbps = "number|nr", FrameTime = "number|nr", HeartbeatTime = "number|nr", HeartbeatTimeMs = "number|ndr", InstanceCount = "number|nr", MemoryTrackingEnabled = "boolean|nr", MovingPrimitivesCount = "number|nr", PhysicsReceiveKbps = "number|nr", PhysicsSendKbps = "number|nr", PhysicsStepTime = "number|nr", PhysicsStepTimeMs = "number|ndr", PrimitivesCount = "number|nr", RenderCPUFrameTime = "number|nr", RenderGPUFrameTime = "number|nr", SceneDrawcallCount = "number|nr", SceneTriangleCount = "number|nr", ShadowsDrawcallCount = "number|nr", ShadowsTriangleCount = "number|nr", UI2DDrawcallCount = "number|nr", UI2DTriangleCount = "number|nr", UI3DDrawcallCount = "number|nr", UI3DTriangleCount = "number|nr" },
	defaults = { ClassName = "Stats", Name = "Stats" },
}
classes.StringValue = {
	base = "ValueBase", create = true, service = false,
	events = { Changed = "", changed = "d" },
	props = { Value = "string|" },
	defaults = { ClassName = "StringValue", Name = "StringValue", Sandboxed = "false", SourceAssetId = "-1", Value = "" },
}
classes.SunRaysEffect = {
	base = "PostEffect", create = true, service = false,
	props = { Intensity = "number|", Spread = "number|" },
	defaults = { ClassName = "SunRaysEffect", Enabled = "true", Intensity = "0.25", Name = "SunRaysEffect", Sandboxed = "false", SourceAssetId = "-1", Spread = "1" },
}
classes.SurfaceAppearance = {
	base = "Instance", create = true, service = false,
	props = { AlphaMode = "#AlphaMode|", Color = "Color3|", ColorMap = "ContentId|sw", ColorMapContent = "Content|w", EmissiveMaskContent = "Content|w", EmissiveStrength = "number|", EmissiveTint = "Color3|", MetalnessMap = "ContentId|sw", MetalnessMapContent = "Content|w", NormalMap = "ContentId|sw", NormalMapContent = "Content|w", ResampleMode = "#ResamplerMode|", RoughnessMap = "ContentId|sw", RoughnessMapContent = "Content|w", SurfaceSlot = "number|", TexturePack = "ContentId|sw", TexturePackContent = "Content|sw" },
	defaults = { AlphaMode = "Overlay", ClassName = "SurfaceAppearance", Color = "1,1,1", EmissiveStrength = "1", EmissiveTint = "1,1,1", Name = "SurfaceAppearance", Sandboxed = "false", SourceAssetId = "-1", TexturePack = "" },
}
classes.SurfaceGui = {
	base = "SurfaceGuiBase", create = true, service = false,
	props = { AlwaysOnTop = "boolean|", Brightness = "number|", CanvasSize = "Vector2|", ClipsDescendants = "boolean|", HorizontalCurvature = "number|sw", LightInfluence = "number|", MaxDistance = "number|", PixelsPerStud = "number|", Shape = "#SurfaceGuiShape|sw", SizingMode = "#SurfaceGuiSizingMode|", ToolPunchThroughDistance = "number|", ZOffset = "number|" },
	defaults = { Active = "true", AlwaysOnTop = "false", AutoLocalize = "true", Brightness = "1", CanvasSize = "800,600", ClassName = "SurfaceGui", ClipsDescendants = "false", Enabled = "true", Face = "Front", LightInfluence = "0", MaxDistance = "0", Name = "SurfaceGui", PixelsPerStud = "50", ResetOnSpawn = "true", Sandboxed = "false", SelectionBehaviorDown = "Escape", SelectionBehaviorLeft = "Escape", SelectionBehaviorRight = "Escape", SelectionBehaviorUp = "Escape", SelectionGroup = "false", SizingMode = "FixedSize", SourceAssetId = "-1", ToolPunchThroughDistance = "0", ZIndexBehavior = "Global", ZOffset = "0" },
}
classes.SurfaceGuiBase = {
	base = "LayerCollector", create = false, service = false,
	props = { Active = "boolean|", Adornee = "@Instance|", Face = "#NormalId|" },
	defaults = { ClassName = "SurfaceGuiBase", Name = "SurfaceGuiBase" },
}
classes.SurfaceLight = {
	base = "Light", create = true, service = false,
	props = { Angle = "number|", Face = "#NormalId|", Range = "number|" },
	defaults = { Angle = "90", Brightness = "1", ClassName = "SurfaceLight", Color = "1,1,1", Enabled = "true", Face = "Front", Name = "SurfaceLight", Range = "16", Sandboxed = "false", Shadows = "false", SourceAssetId = "-1" },
}
classes.Team = {
	base = "Instance", create = true, service = false,
	methods = { GetPlayers = "|" },
	events = { PlayerAdded = "", PlayerRemoved = "" },
	props = { AutoAssignable = "boolean|", AutoColorCharacters = "boolean|nd", ChildOrder = "number|sw", Score = "number|nd", TeamColor = "BrickColor|" },
	defaults = { AutoAssignable = "true", ClassName = "Team", Name = "Team", Sandboxed = "false", SourceAssetId = "-1", TeamColor = "1" },
}
classes.Teams = {
	base = "Instance", create = false, service = true,
	methods = { GetTeams = "|", RebalanceTeams = "|d" },
	defaults = { ClassName = "Teams", Name = "Teams", Sandboxed = "false", SourceAssetId = "-1" },
}
classes.TeleportOptions = {
	base = "Instance", create = true, service = false,
	methods = { GetTeleportData = "|", SetTeleportData = "Variant|" },
	props = { ForcePublicServer = "boolean|", ReservedServerAccessCode = "string|d", ReservedServerId = "string|", ServerInstanceId = "string|", ShouldReserveServer = "boolean|d", VipServerId = "string|" },
	defaults = { ClassName = "TeleportOptions", Name = "TeleportOptions", ReservedServerAccessCode = "", Sandboxed = "false", ServerInstanceId = "", ShouldReserveServer = "false", SourceAssetId = "-1" },
}
classes.TeleportService = {
	base = "Instance", create = false, service = true,
	methods = { Block = "|s", GetArrivingTeleportGui = "|", GetLocalPlayerTeleportData = "|", GetPlayerPlaceInstanceAsync = "number|y", GetTeleportSetting = "string|", GetThirdPartyTeleportInfo = "boolean|s", PromptExperienceDetailsAsync = "@Player,number|y", PromptExperienceDetailsCompleted = "#PromptExperienceDetailsResult,string?|s", ReserveServer = "number|yd", ReserveServerAsync = "number|yd", SetTeleportGui = "@Instance|", SetTeleportSetting = "string,Variant|", Teleport = "number,@Instance?,Variant,@Instance?|", TeleportAsync = "number,Instances,@Instance?|y", TeleportCancel = "|s", TeleportPartyAsync = "number,Instances,Variant,@Instance?|yd", TeleportReconnect = "|s", TeleportSwitchServer = "Array?|s", TeleportToPlaceInstance = "number,string,@Instance?,string?,Variant,@Instance?|d", TeleportToPrivateServer = "number,string,Instances,string?,Variant,@Instance?|d", TeleportToSpawnByName = "number,string,@Instance?,Variant,@Instance?|d", TeleportTrustedBackForth = "boolean|s", TeleportTrustedBackHistory = "number|s", TeleportedPlacesBackHistory = "|s", TeleportedUniversesBackHistory = "|s", UnblockAsync = "|sy" },
	events = { LocalPlayerArrivedFromTeleport = "", MenuTeleportAttempt = "s", OpenExperienceDetailsPrompt = "s", ReconnectTeleportInitFailed = "s", TeleportInitFailed = "" },
	props = { CustomizedTeleportUI = "boolean|nd" },
	defaults = { ClassName = "TeleportService", Name = "TeleportService", Sandboxed = "false", SourceAssetId = "-1" },
}
classes.Terrain = {
	base = "BasePart", create = false, service = false,
	methods = { AnnounceExpandedTerrainRestart = "number|s", AutowedgeCell = "number,number,number|d", AutowedgeCells = "Region3int16|d", CanSmoothVoxelsBeUpgraded = "|s", CancelExpandedTerrainRestart = "|s", CellCenterToWorld = "number,number,number|", CellCornerToWorld = "number,number,number|", Clear = "|", ClearVoxelsAsync_beta = "Region3,Array|", ConvertToSmooth = "|sd", CopyRegion = "Region3int16|", CountCells = "|", CreateVoxelBuffer_beta = "|s", DrawBufferAsync = "CFrame,number,number,@VoxelBuffer,Dictionary|sy", FillBall = "Vector3,number,#Material|", FillBallSlot = "Vector3,number,number|s", FillBlock = "CFrame,Vector3,#Material|", FillBlockSlot = "CFrame,Vector3,number|s", FillCylinder = "CFrame,number,number,#Material|", FillCylinderSlot = "CFrame,number,number,number|s", FillRegion = "Region3,number,#Material|", FillRegionSlot = "Region3,number,number|s", FillWedge = "CFrame,Vector3,#Material|", FillWedgeSlot = "CFrame,Vector3,number|s", GenerateWaterFlowMap = "boolean|s", GetCell = "number,number,number|d", GetMaterialColor = "#Material|", GetMaterialSlot = "number|", GetTerrainWireframe = "CFrame,Vector3|s", GetWaterCell = "number,number,number|d", IsMaterialSlotInvalid = "number|s", IterateVoxelsAsync_beta = "Region3,number,Array|", ModifyVoxelsAsync_beta = "Region3,number,Array|", PasteRegion = "@TerrainRegion,Vector3int16,boolean|", ReadBufferAsync = "Region3,number|sy", ReadVoxelChannels = "Region3,number,Array|", ReadVoxels = "Region3,number|", ReadVoxelsAsync_beta = "Region3,number,Array|", ReplaceMaterial = "Region3,number,#Material,#Material|", ReplaceMaterialInTransform = "CFrame,Vector3,#Material,#Material|s", ReplaceMaterialInTransformSubregion = "CFrame,Vector3,#Material,#Material,Region3int16|s", ReplaceMaterialInTransformSubregionSlot = "CFrame,Vector3,number,number,Region3int16|s", ResetMaterialSlot = "number|", ResetWaterFlowMap = "|s", SetCell = "number,number,number,#CellMaterial,#CellBlock,#CellOrientation|d", SetCells = "Region3int16,#CellMaterial,#CellBlock,#CellOrientation|d", SetMaterialColor = "#Material,Color3|", SetMaterialInTransform = "CFrame,Vector3,#Material|s", SetMaterialInTransformSubregion = "CFrame,Vector3,#Material,Region3int16|s", SetMaterialInTransformSubregionSlot = "CFrame,Vector3,number,Region3int16|s", SetMaterialSlot = "number,#Material,string,Color3|", SetWaterCell = "number,number,number,#WaterForce,#WaterDirection|d", SmoothRegion = "Region3,number,number|s", SmoothRegionMaterialSlots = "Region3,number,number|s", WorldToCell = "Vector3|", WorldToCellPreferEmpty = "Vector3|", WorldToCellPreferSolid = "Vector3|", WriteVoxelChannels = "Region3,number,Dictionary|", WriteVoxels = "Region3,number,Array,Array|", WriteVoxelsAsync_beta = "Region3,number,Array|" },
	events = { ExpandedTerrainRestartAnnounced = "s", ExpandedTerrainRestartCancelled = "s", GridBackendReloadRequired = "s", ServerExpandedTerrainRestartAnnouncementRequested = "s", ServerExpandedTerrainRestartCancellationRequested = "s" },
	props = { Decoration = "boolean|", ExpandedTerrainResolved = "boolean|sw", GrassLength = "number|", IsSmooth = "boolean|ndr", LastUsedModificationMethod = "#TerrainAcquisitionMethod|swn", MaterialColors = "BinaryString|x", MaxExtents = "Region3int16|nr", SmoothVoxelsUpgraded = "boolean|sw", WaterColor = "Color3|", WaterReflectance = "number|", WaterTransparency = "number|", WaterWaveSize = "number|", WaterWaveSpeed = "number|" },
	defaults = { Anchored = "true", AudioCanCollide = "true", BackParamA = "-0.5", BackParamB = "0.5", BackSurface = "Smooth", BackSurfaceInput = "NoInput", BottomParamA = "-0.5", BottomParamB = "0.5", BottomSurface = "Inlet", BottomSurfaceInput = "NoInput", CFrame = "0,0,0,1,0,0,0,1,0,0,0,1", CanCollide = "true", CanQuery = "true", CanTouch = "true", CastShadow = "true", ClassName = "Terrain", CollisionGroup = "Default", CollisionGroupId = "0", Color = "0.639216,0.635294,0.647059", Decoration = "false", EnableFluidForces = "true", FrontParamA = "-0.5", FrontParamB = "0.5", FrontSurface = "Smooth", FrontSurfaceInput = "NoInput", GrassLength = "0.7", LeftParamA = "-0.5", LeftParamB = "0.5", LeftSurface = "Smooth", LeftSurfaceInput = "NoInput", Locked = "true", Massless = "false", Material = "Plastic", MaterialVariant = "", Name = "Terrain", PivotOffset = "0,0,0,1,0,0,0,1,0,0,0,1", Reflectance = "0", RightParamA = "-0.5", RightParamB = "0.5", RightSurface = "Smooth", RightSurfaceInput = "NoInput", RootPriority = "0", RotVelocity = "0,0,0", Sandboxed = "false", Size = "2044,252,2044", SmoothVoxelsUpgraded = "false", SourceAssetId = "-1", TopParamA = "-0.5", TopParamB = "0.5", TopSurface = "Studs", TopSurfaceInput = "NoInput", Transparency = "0", Velocity = "0,0,0", WaterColor = "0.05,0.33,0.36", WaterReflectance = "1", WaterTransparency = "0.3", WaterWaveSize = "0.15", WaterWaveSpeed = "10" },
}
classes.TestService = {
	base = "Instance", create = true, service = true,
	methods = { CaptureScreenshotAsync = "string?,Dictionary?|y", Check = "boolean,string,@Instance?,number?|", Checkpoint = "string,@Instance?,number?|", ConvertSlimAcrToObj = "string,string|s", CreateAndSavePropertySet = "@Instance|s", CreateExtraAssetsFileFromPropertySet = "string|s", Done = "|", Error = "string,@Instance?,number?|", Fail = "string,@Instance?,number?|", FetchExtraAssets = "string|s", FetchTestControlsAsync = "string|y", GetTestControlSchema = "string|", GetTestControls = "string|", ListTests = "|", Message = "string,@Instance?,number?|", RegisterRunner = "string,Dictionary|", RegisterSuite = "string,Dictionary?|", RegisterTest = "string,Function,Dictionary?|", RegisterTestLegacy = "Dictionary|d", RequestValidationAsync = "string,string,Variant|y", Require = "boolean,string,@Instance?,number?|", ResetTestControl = "string,string|", ResetTestRegistry = "|", Run = "|syd", RunAsync = "|sy", RunTestsAsync = "Dictionary?|y", ScopeTime = "|", SetTestControl = "string,string,Variant|", SignalProfilingCapture = "string?,Dictionary?|", SignalProfilingStart = "string?,Dictionary?|", SignalProfilingStop = "string?|", StartAudioCaptureAsync = "string?,Dictionary?|y", StartTestSession = "|", StartVideoCaptureAsync = "string?,Dictionary?|y", StopAudioCaptureAsync = "|y", StopTestSession = "|", StopVideoCaptureAsync = "|y", TakeSnapshot = "string,@Instance?|", TranscodePropertySet = "string,string|s", Warn = "boolean,string,@Instance?,number?|", getTestSessionProviderStats = "string|", isFeatureEnabled = "string|" },
	events = { ServerCollectConditionalResult = "", ServerCollectResult = "", TestRegistryChanged = "" },
	props = { AutoRuns = "boolean|", Description = "string|", Enabled = "boolean|nr", ErrorCount = "number|nr", ExecuteWithStudioRun = "boolean|", Is30FpsThrottleEnabled = "boolean|nd", IsPhysicsEnvironmentalThrottled = "boolean|", IsSleepAllowed = "boolean|", NumberOfPlayers = "number|", SimulateSecondsLag = "number|", TestCount = "number|nr", ThrottlePhysicsToRealtime = "boolean|", Timeout = "number|", WarnCount = "number|nr" },
	defaults = { AutoRuns = "true", ClassName = "TestService", Description = "", ExecuteWithStudioRun = "false", IsPhysicsEnvironmentalThrottled = "true", IsSleepAllowed = "true", Name = "TestService", NumberOfPlayers = "0", Sandboxed = "false", SimulateSecondsLag = "0", SourceAssetId = "-1", ThrottlePhysicsToRealtime = "true", Timeout = "10" },
}
classes.TextBox = {
	base = "GuiObject", create = true, service = false,
	methods = { CaptureFocus = "|", IsFocused = "|", ReleaseFocus = "boolean?|", ResetKeyboardMode = "|s", SetTextFromInput = "string|s" },
	events = { FocusLost = "", Focused = "", ReturnPressedFromOnScreenKeyboard = "" },
	props = { ClearTextOnFocus = "boolean|", ContentText = "string|nr", CursorPosition = "number|", Font = "#Font|n", FontFace = "Font|", FontSize = "#FontSize|nd", LineHeight = "number|", LocalizationMatchIdentifier = "string|swn", LocalizationMatchedSourceText = "string|swn", ManualFocusRelease = "boolean|swn", MaxVisibleGraphemes = "number|", MultiLine = "boolean|", OpenTypeFeatures = "string|", OpenTypeFeaturesError = "string|nr", OverlayNativeInput = "boolean|swn", PlaceholderColor3 = "Color3|", PlaceholderText = "string|", ReturnKeyType = "#ReturnKeyType|swn", RichText = "boolean|", SelectionStart = "number|", ShouldEmitReturnEvents = "boolean|swn", ShouldEmitTabEvents = "boolean|swn", ShouldEmitUpAndDownArrowEvents = "boolean|swn", ShowNativeInput = "boolean|", Text = "string|", TextBounds = "Vector2|nr", TextColor = "BrickColor|nd", TextColor3 = "Color3|", TextDirection = "#TextDirection|", TextEditable = "boolean|", TextFits = "boolean|nr", TextInputType = "#TextInputType|swn", TextScaled = "boolean|", TextSize = "number|", TextStrokeColor3 = "Color3|", TextStrokeTransparency = "number|", TextTransparency = "number|", TextTruncate = "#TextTruncate|", TextWrap = "boolean|nd", TextWrapped = "boolean|", TextXAlignment = "#TextXAlignment|", TextYAlignment = "#TextYAlignment|" },
	defaults = { Active = "true", AnchorPoint = "0,0", AutoLocalize = "true", AutomaticSize = "None", BackgroundColor3 = "0.639216,0.635294,0.647059", BackgroundTransparency = "0", BorderColor3 = "0.105882,0.164706,0.207843", BorderMode = "Outline", BorderSizePixel = "1", ClassName = "TextBox", ClearTextOnFocus = "true", ClipsDescendants = "false", Draggable = "false", FontFace = "rbxasset://fonts/families/LegacyArial.json,Regular,Normal", Interactable = "true", LayoutOrder = "0", LineHeight = "1", LocalizationMatchIdentifier = "", LocalizationMatchedSourceText = "", MaxVisibleGraphemes = "-1", MultiLine = "false", Name = "TextBox", OpenTypeFeatures = "", PlaceholderColor3 = "0.7,0.7,0.7", PlaceholderText = "", Position = "0,0,0,0", RichText = "false", Rotation = "0", Sandboxed = "false", Selectable = "true", SelectionBehaviorDown = "Escape", SelectionBehaviorLeft = "Escape", SelectionBehaviorRight = "Escape", SelectionBehaviorUp = "Escape", SelectionGroup = "false", SelectionOrder = "0", ShowNativeInput = "true", Size = "0,0,0,0", SizeConstraint = "RelativeXY", SourceAssetId = "-1", Text = "TextBox", TextColor3 = "0.105882,0.164706,0.207843", TextDirection = "Auto", TextEditable = "true", TextScaled = "false", TextSize = "8", TextStrokeColor3 = "0,0,0", TextStrokeTransparency = "1", TextTransparency = "0", TextTruncate = "None", TextWrapped = "false", TextXAlignment = "Center", TextYAlignment = "Center", Visible = "true", ZIndex = "1" },
}
classes.TextButton = {
	base = "GuiButton", create = true, service = false,
	methods = { SetTextFromInput = "string|s" },
	props = { ContentText = "string|nr", Font = "#Font|n", FontFace = "Font|", FontSize = "#FontSize|nd", LineHeight = "number|", LocalizationMatchIdentifier = "string|swn", LocalizationMatchedSourceText = "string|swn", LocalizedText = "string|nr", MaxVisibleGraphemes = "number|", OpenTypeFeatures = "string|", OpenTypeFeaturesError = "string|nr", RichText = "boolean|", Text = "string|", TextBounds = "Vector2|nr", TextColor = "BrickColor|nd", TextColor3 = "Color3|", TextDirection = "#TextDirection|", TextFits = "boolean|nr", TextScaled = "boolean|", TextSize = "number|", TextStrokeColor3 = "Color3|", TextStrokeTransparency = "number|", TextTransparency = "number|", TextTruncate = "#TextTruncate|", TextWrap = "boolean|nd", TextWrapped = "boolean|", TextXAlignment = "#TextXAlignment|", TextYAlignment = "#TextYAlignment|" },
	defaults = { Active = "true", AnchorPoint = "0,0", AutoButtonColor = "true", AutoLocalize = "true", AutomaticSize = "None", BackgroundColor3 = "0.639216,0.635294,0.647059", BackgroundTransparency = "0", BorderColor3 = "0.105882,0.164706,0.207843", BorderMode = "Outline", BorderSizePixel = "1", ClassName = "TextButton", ClipsDescendants = "false", Draggable = "false", FontFace = "rbxasset://fonts/families/LegacyArial.json,Regular,Normal", Interactable = "true", LayoutOrder = "0", LineHeight = "1", LocalizationMatchIdentifier = "", LocalizationMatchedSourceText = "", MaxVisibleGraphemes = "-1", Modal = "false", Name = "TextButton", OpenTypeFeatures = "", Position = "0,0,0,0", RichText = "false", Rotation = "0", Sandboxed = "false", Selectable = "true", Selected = "false", SelectionBehaviorDown = "Escape", SelectionBehaviorLeft = "Escape", SelectionBehaviorRight = "Escape", SelectionBehaviorUp = "Escape", SelectionGroup = "false", SelectionOrder = "0", Size = "0,0,0,0", SizeConstraint = "RelativeXY", SourceAssetId = "-1", Style = "Custom", Text = "Button", TextColor3 = "0.105882,0.164706,0.207843", TextDirection = "Auto", TextScaled = "false", TextSize = "8", TextStrokeColor3 = "0,0,0", TextStrokeTransparency = "1", TextTransparency = "0", TextTruncate = "None", TextWrapped = "false", TextXAlignment = "Center", TextYAlignment = "Center", Visible = "true", ZIndex = "1" },
}
classes.TextChannel = {
	base = "Instance", create = true, service = false,
	callbacks = { OnIncomingMessage = "", ShouldDeliverCallback = "" },
	methods = { AddUserAsync = "number|y", DisplaySystemMessage = "string,string?|", SendAsync = "string,string?|y", SendDictatedSpeechAsync = "string,Dictionary?|sy", SendInternalAsync = "string,string?,Dictionary?|sy", SendPresetAsync = "string,Dictionary?|sy", SetDirectChatRequester = "@Player|" },
	events = { MessageReceived = "" },
	props = { AddPlayersOnJoin = "boolean|", DirectChatRequester = "@Player|nr", IsDefaultTextChannel = "boolean|sw" },
	defaults = { ClassName = "TextChannel", Name = "TextChannel", Sandboxed = "false", SourceAssetId = "-1" },
}
classes.TextChatService = {
	base = "Instance", create = false, service = true,
	callbacks = { OnBubbleAdded = "", OnChatWindowAdded = "", OnIncomingMessage = "" },
	methods = { CanUserChatAsync = "number|y", CanUsersChatAsync = "number,number|y", CanUsersDirectChatAsync = "number,Array|y", CanUsersWhisperAsync = "number,number|sy", ChatIsLoaded = "|s", DisplayBubble = "@Instance,string|", GetChatGroupsAsync = "Instances|y", GetChatableUserCountAsync = "number,string|sy", GetPresetsAsync = "|sy", GetTextChannelWindows = "|s", HasAllocatedUniverseChatContext = "string|s", IsProtectedChatEnabled = "|s", OnUserChatSettingUpdateAsync = "string,string|sy", SendDictatedSpeechUniverseChatAsync = "string,Dictionary?|sy", SendEnableChatButtonClicked = "|s", SendEnableChatButtonShown = "|s", SendExpChatLoadSuccess = "number,Dictionary?,string?,string?|s", SendExpChatMessageClientRendered = "@TextChatMessage,string?,number?,string?,Array?|s", SendExpChatWindowScroll = "string?,string?|s", SendExpChatWindowStatusChange = "number,number,number,number,string?,string?|s", SendTextChatCommandClientSent = "string,string?,string?|s", SendUniverseChatMessageAsync = "string,string,Dictionary?|sy", SendUniverseChatPresetAsync = "string,Dictionary?|sy", setModerationModeEnabled = "number,boolean|s" },
	events = { BubbleDisplayed = "", ChatActionReceived = "s", CoreMessageReceived = "s", ExpChatFeatureValueChanged = "s", MessageReceived = "", OnIncomingMessageEvent = "s", SendingMessage = "", SendingUniverseChatMessage = "s", TextChannelWindowAdded = "s", TextChannelWindowRemoved = "s", UniverseChatChannelAllocated = "s", UniverseChatMessageReceived = "s", UserMessageIntentSent = "s" },
	props = { ChatTranslationEnabled = "boolean|n", ChatTranslationFTUXShown = "boolean|swn", ChatTranslationToggleEnabled = "boolean|swn", ChatVersion = "#ChatVersion|w", CreateDefaultCommands = "boolean|", CreateDefaultTextChannels = "boolean|", HasSeenDeprecationDialog = "boolean|swn", IsLegacyChatDisabled = "boolean|sw", PlatformIntegratedChat = "#RolloutState|sw" },
	defaults = { ChatTranslationFTUXShown = "true", ChatTranslationToggleEnabled = "false", ChatVersion = "LegacyChatService", ClassName = "TextChatService", CreateDefaultCommands = "true", CreateDefaultTextChannels = "true", HasSeenDeprecationDialog = "false", IsLegacyChatDisabled = "false", Name = "TextChatService", Sandboxed = "false", SourceAssetId = "-1" },
}
classes.TextFilterResult = {
	base = "Instance", create = false, service = false,
	methods = { GetChatForUserAsync = "number|yd", GetNonChatStringForBroadcastAsync = "|y", GetNonChatStringForUserAsync = "number|y" },
	defaults = { ClassName = "TextFilterResult", Name = "TextFilterResult" },
}
classes.TextGenerator = {
	base = "Instance", create = true, service = false,
	methods = { GenerateTextAsync = "Dictionary|y" },
	props = { Seed = "number|", SystemPrompt = "string|", Temperature = "number|", TopP = "number|" },
	defaults = { ClassName = "TextGenerator", Name = "TextGenerator", Sandboxed = "false", Seed = "0", SourceAssetId = "-1", SystemPrompt = "", Temperature = "0.7", TopP = "0.9" },
}
classes.TextLabel = {
	base = "GuiLabel", create = true, service = false,
	methods = { SetTextFromInput = "string|s" },
	props = { ContentText = "string|nr", Font = "#Font|n", FontFace = "Font|", FontSize = "#FontSize|nd", LineHeight = "number|", LocalizationMatchIdentifier = "string|swn", LocalizationMatchedSourceText = "string|swn", LocalizedText = "string|nr", MaxVisibleGraphemes = "number|", OpenTypeFeatures = "string|", OpenTypeFeaturesError = "string|nr", RichText = "boolean|", Text = "string|", TextBounds = "Vector2|nr", TextColor = "BrickColor|nd", TextColor3 = "Color3|", TextDirection = "#TextDirection|", TextFits = "boolean|nr", TextScaled = "boolean|", TextSize = "number|", TextStrokeColor3 = "Color3|", TextStrokeTransparency = "number|", TextTransparency = "number|", TextTruncate = "#TextTruncate|", TextWrap = "boolean|nd", TextWrapped = "boolean|", TextXAlignment = "#TextXAlignment|", TextYAlignment = "#TextYAlignment|" },
	defaults = { Active = "false", AnchorPoint = "0,0", AutoLocalize = "true", AutomaticSize = "None", BackgroundColor3 = "0.639216,0.635294,0.647059", BackgroundTransparency = "0", BorderColor3 = "0.105882,0.164706,0.207843", BorderMode = "Outline", BorderSizePixel = "1", ClassName = "TextLabel", ClipsDescendants = "false", Draggable = "false", FontFace = "rbxasset://fonts/families/LegacyArial.json,Regular,Normal", Interactable = "true", LayoutOrder = "0", LineHeight = "1", LocalizationMatchIdentifier = "", LocalizationMatchedSourceText = "", MaxVisibleGraphemes = "-1", Name = "TextLabel", OpenTypeFeatures = "", Position = "0,0,0,0", RichText = "false", Rotation = "0", Sandboxed = "false", Selectable = "false", SelectionBehaviorDown = "Escape", SelectionBehaviorLeft = "Escape", SelectionBehaviorRight = "Escape", SelectionBehaviorUp = "Escape", SelectionGroup = "false", SelectionOrder = "0", Size = "0,0,0,0", SizeConstraint = "RelativeXY", SourceAssetId = "-1", Text = "Label", TextColor3 = "0.105882,0.164706,0.207843", TextDirection = "Auto", TextScaled = "false", TextSize = "8", TextStrokeColor3 = "0,0,0", TextStrokeTransparency = "1", TextTransparency = "0", TextTruncate = "None", TextWrapped = "false", TextXAlignment = "Center", TextYAlignment = "Center", Visible = "true", ZIndex = "1" },
}
classes.TextService = {
	base = "Instance", create = false, service = true,
	methods = { FilterAndTranslateStringAsync = "string,number,Array,#TextFilterContext?|y", FilterStringAsync = "string,number,#TextFilterContext?|y", GetFamilyInfoAsync = "ContentId|y", GetFontMemoryData = "|s", GetTextBoundsAsync = "@GetTextBoundsParams|y", GetTextSize = "string,number,#Font,Vector2|", GetTextSizeOffsetAsync = "number,Font|y", SetResolutionScale = "number|s" },
	defaults = { ClassName = "TextService", Name = "TextService" },
}
classes.Texture = {
	base = "Decal", create = true, service = false,
	props = { OffsetStudsU = "number|", OffsetStudsV = "number|", StudsPerTileU = "number|", StudsPerTileV = "number|" },
	defaults = { ClassName = "Texture", Name = "Texture", OffsetStudsU = "0", OffsetStudsV = "0", StudsPerTileU = "2", StudsPerTileV = "2" },
}
classes.Tool = {
	base = "BackpackItem", create = true, service = false,
	methods = { Activate = "|", Deactivate = "|" },
	events = { Activated = "", Deactivated = "", Equipped = "", Unequipped = "" },
	props = { CanBeDropped = "boolean|", Enabled = "boolean|", Grip = "CFrame|", GripForward = "Vector3|n", GripPos = "Vector3|n", GripRight = "Vector3|n", GripUp = "Vector3|n", ManualActivationOnly = "boolean|", RequiresHandle = "boolean|", ToolTip = "string|" },
	defaults = { CanBeDropped = "true", ClassName = "Tool", Enabled = "true", Grip = "0,0,0,1,0,0,0,1,0,0,0,1", ManualActivationOnly = "false", Name = "Tool", RequiresHandle = "true", ToolTip = "" },
}
classes.Torque = {
	base = "Constraint", create = true, service = false,
	props = { RelativeTo = "#ActuatorRelativeTo|", Torque = "Vector3|" },
	defaults = { ClassName = "Torque", Color = "23", Enabled = "true", Name = "Torque", RelativeTo = "Attachment0", Sandboxed = "false", SourceAssetId = "-1", Torque = "0,0,0", Visible = "false" },
}
classes.Trail = {
	base = "Instance", create = true, service = false,
	methods = { Clear = "|" },
	props = { Attachment0 = "@Attachment|", Attachment1 = "@Attachment|", Brightness = "number|", Color = "ColorSequence|", Enabled = "boolean|", FaceCamera = "boolean|", Lifetime = "number|", LightEmission = "number|", LightInfluence = "number|", LocalTransparencyModifier = "number|n", MaxLength = "number|", MinLength = "number|", Texture = "ContentId|", TextureContent = "Content|", TextureLength = "number|", TextureMode = "#TextureMode|", Transparency = "NumberSequence|", WidthScale = "NumberSequence|" },
	defaults = { Brightness = "1", ClassName = "Trail", Color = "0,1,1,1;1,1,1,1", Enabled = "true", FaceCamera = "false", Lifetime = "2", LightEmission = "0", LightInfluence = "0", MaxLength = "0", MinLength = "0.1", Name = "Trail", Sandboxed = "false", SourceAssetId = "-1", Texture = "", TextureLength = "1", TextureMode = "Stretch", Transparency = "0,0.5,0;1,0.5,0", WidthScale = "0,1,0;1,1,0" },
}
classes.TriangleMeshPart = {
	base = "BasePart", create = false, service = false,
	props = { CollisionFidelity = "#CollisionFidelity|n", CollisionPrecision = "number|wn", FluidFidelity = "#FluidFidelity|n", MeshSize = "Vector3|nr", UnscaledCofm = "Vector3|sw", UnscaledVolInertiaDiags = "Vector3|sw", UnscaledVolInertiaOffDiags = "Vector3|sw", UnscaledVolume = "number|sw" },
	defaults = { ClassName = "TriangleMeshPart", Name = "TriangleMeshPart" },
}
classes.TrussPart = {
	base = "BasePart", create = true, service = false,
	props = { Style = "#Style|n" },
	defaults = { Anchored = "false", AudioCanCollide = "true", BackParamA = "-0.5", BackParamB = "0.5", BackSurface = "Universal", BackSurfaceInput = "NoInput", BottomParamA = "-0.5", BottomParamB = "0.5", BottomSurface = "Universal", BottomSurfaceInput = "NoInput", CFrame = "0,0,0,1,0,0,0,1,0,0,0,1", CanCollide = "true", CanQuery = "true", CanTouch = "true", CastShadow = "true", ClassName = "TrussPart", CollisionGroup = "Default", CollisionGroupId = "0", Color = "0.639216,0.635294,0.647059", EnableFluidForces = "true", FrontParamA = "-0.5", FrontParamB = "0.5", FrontSurface = "Universal", FrontSurfaceInput = "NoInput", LeftParamA = "-0.5", LeftParamB = "0.5", LeftSurface = "Universal", LeftSurfaceInput = "NoInput", Locked = "false", Massless = "false", Material = "Plastic", MaterialVariant = "", Name = "TrussPart", PivotOffset = "0,0,0,1,0,0,0,1,0,0,0,1", Reflectance = "0", RightParamA = "-0.5", RightParamB = "0.5", RightSurface = "Universal", RightSurfaceInput = "NoInput", RootPriority = "0", RotVelocity = "0,0,0", Sandboxed = "false", Size = "2,2,2", SourceAssetId = "-1", TopParamA = "-0.5", TopParamB = "0.5", TopSurface = "Universal", TopSurfaceInput = "NoInput", Transparency = "0", Velocity = "0,0,0" },
}
classes.Tween = {
	base = "TweenBase", create = true, service = false,
	props = { Instance = "@Instance|nr", TweenInfo = "TweenInfo|nr" },
	defaults = { ClassName = "Tween", Name = "Tween", Sandboxed = "false", SourceAssetId = "-1" },
}
classes.TweenBase = {
	base = "Instance", create = false, service = false,
	methods = { Cancel = "|", Pause = "|", Play = "|" },
	events = { Completed = "" },
	props = { PlaybackState = "#PlaybackState|nr" },
	defaults = { ClassName = "TweenBase", Name = "TweenBase" },
}
classes.TweenService = {
	base = "Instance", create = false, service = true,
	methods = { Create = "@Instance,TweenInfo,Dictionary|", GetValue = "number,#EasingStyle,#EasingDirection|", GetValueFromTweenInfo = "TweenInfo,number|s", SmoothDamp = "Variant,Variant,Variant,number,number?,number?|" },
	defaults = { ClassName = "TweenService", Name = "TweenService", Sandboxed = "false", SourceAssetId = "-1" },
}
classes.UIAspectRatioConstraint = {
	base = "UIConstraint", create = true, service = false,
	props = { AspectRatio = "number|", AspectType = "#AspectType|", DominantAxis = "#DominantAxis|" },
	defaults = { AspectRatio = "1", AspectType = "FitWithinMaxSize", ClassName = "UIAspectRatioConstraint", DominantAxis = "Width", Name = "UIAspectRatioConstraint", Sandboxed = "false", SourceAssetId = "-1" },
}
classes.UIBase = {
	base = "Instance", create = false, service = false,
	defaults = { ClassName = "UIBase", Name = "UIBase" },
}
classes.UIComponent = {
	base = "UIBase", create = false, service = false,
	defaults = { ClassName = "UIComponent", Name = "UIComponent" },
}
classes.UIConstraint = {
	base = "UIComponent", create = false, service = false,
	defaults = { ClassName = "UIConstraint", Name = "UIConstraint" },
}
classes.UICorner = {
	base = "UIComponent", create = true, service = false,
	props = { BottomLeftRadius = "UDim|", BottomRightRadius = "UDim|", CornerRadius = "UDim|n", TopLeftRadius = "UDim|", TopRightRadius = "UDim|" },
	defaults = { ClassName = "UICorner", CornerRadius = "0,8", Name = "UICorner", Sandboxed = "false", SourceAssetId = "-1" },
}
classes.UIFlexItem = {
	base = "UIComponent", create = true, service = false,
	props = { FlexMode = "#UIFlexMode|", GrowRatio = "number|", ItemLineAlignment = "#ItemLineAlignment|", ShrinkRatio = "number|" },
	defaults = { ClassName = "UIFlexItem", FlexMode = "None", GrowRatio = "0", ItemLineAlignment = "Automatic", Name = "UIFlexItem", Sandboxed = "false", ShrinkRatio = "0", SourceAssetId = "-1" },
}
classes.UIGradient = {
	base = "UIComponent", create = true, service = false,
	props = { Color = "ColorSequence|", Enabled = "boolean|", Offset = "Vector2|", Rotation = "number|", Scale = "number|", TileMode = "#GradientTileMode|", Transparency = "NumberSequence|", Type = "#GradientType|" },
	defaults = { ClassName = "UIGradient", Color = "0,1,1,1;1,1,1,1", Enabled = "true", Name = "UIGradient", Offset = "0,0", Rotation = "0", Sandboxed = "false", SourceAssetId = "-1", Transparency = "0,0,0;1,0,0" },
}
classes.UIGridLayout = {
	base = "UIGridStyleLayout", create = true, service = false,
	props = { AbsoluteCellCount = "Vector2|nr", AbsoluteCellSize = "Vector2|nr", CellPadding = "UDim2|", CellSize = "UDim2|", FillDirectionMaxCells = "number|", StartCorner = "#StartCorner|" },
	defaults = { CellPadding = "0,5,0,5", CellSize = "0,100,0,100", ClassName = "UIGridLayout", FillDirection = "Horizontal", FillDirectionMaxCells = "0", HorizontalAlignment = "Left", Name = "UIGridLayout", Sandboxed = "false", SortOrder = "Name", SourceAssetId = "-1", StartCorner = "TopLeft", VerticalAlignment = "Top" },
}
classes.UIGridStyleLayout = {
	base = "UILayout", create = false, service = false,
	methods = { ApplyLayout = "|d", SetCustomSortFunction = "Function?|d" },
	props = { AbsoluteContentSize = "Vector2|nr", FillDirection = "#FillDirection|", HorizontalAlignment = "#HorizontalAlignment|", SortOrder = "#SortOrder|", VerticalAlignment = "#VerticalAlignment|" },
	defaults = { ClassName = "UIGridStyleLayout", Name = "UIGridStyleLayout" },
}
classes.UILayout = {
	base = "UIComponent", create = false, service = false,
	defaults = { ClassName = "UILayout", Name = "UILayout" },
}
classes.UIListLayout = {
	base = "UIGridStyleLayout", create = true, service = false,
	props = { HorizontalFlex = "#UIFlexAlignment|", ItemLineAlignment = "#ItemLineAlignment|", Padding = "UDim|", VerticalFlex = "#UIFlexAlignment|", Wraps = "boolean|" },
	defaults = { ClassName = "UIListLayout", FillDirection = "Vertical", HorizontalAlignment = "Left", HorizontalFlex = "None", ItemLineAlignment = "Automatic", Name = "UIListLayout", Padding = "0,0", Sandboxed = "false", SortOrder = "Name", SourceAssetId = "-1", VerticalAlignment = "Top", VerticalFlex = "None", Wraps = "false" },
}
classes.UIPadding = {
	base = "UIComponent", create = true, service = false,
	props = { PaddingBottom = "UDim|", PaddingLeft = "UDim|", PaddingRight = "UDim|", PaddingTop = "UDim|" },
	defaults = { ClassName = "UIPadding", Name = "UIPadding", PaddingBottom = "0,0", PaddingLeft = "0,0", PaddingRight = "0,0", PaddingTop = "0,0", Sandboxed = "false", SourceAssetId = "-1" },
}
classes.UIPageLayout = {
	base = "UIGridStyleLayout", create = true, service = false,
	methods = { JumpTo = "@Instance|", JumpToIndex = "number|", Next = "|", Previous = "|" },
	events = { PageEnter = "", PageLeave = "", Stopped = "" },
	props = { Animated = "boolean|", Circular = "boolean|", CurrentPage = "@GuiObject|nr", EasingDirection = "#EasingDirection|", EasingStyle = "#EasingStyle|", GamepadInputEnabled = "boolean|", Padding = "UDim|", ScrollWheelInputEnabled = "boolean|", TouchInputEnabled = "boolean|", TweenTime = "number|" },
	defaults = { Animated = "true", Circular = "false", ClassName = "UIPageLayout", EasingDirection = "Out", EasingStyle = "Back", FillDirection = "Horizontal", GamepadInputEnabled = "true", HorizontalAlignment = "Left", Name = "UIPageLayout", Padding = "0,0", Sandboxed = "false", ScrollWheelInputEnabled = "true", SortOrder = "Name", SourceAssetId = "-1", TouchInputEnabled = "true", TweenTime = "1", VerticalAlignment = "Top" },
}
classes.UIScale = {
	base = "UIComponent", create = true, service = false,
	props = { Scale = "number|" },
	defaults = { ClassName = "UIScale", Name = "UIScale", Sandboxed = "false", Scale = "1", SourceAssetId = "-1" },
}
classes.UISizeConstraint = {
	base = "UIConstraint", create = true, service = false,
	props = { MaxSize = "Vector2|", MinSize = "Vector2|" },
	defaults = { ClassName = "UISizeConstraint", MaxSize = "inf,inf", MinSize = "0,0", Name = "UISizeConstraint", Sandboxed = "false", SourceAssetId = "-1" },
}
classes.UIStroke = {
	base = "UIComponent", create = true, service = false,
	props = { ApplyStrokeMode = "#ApplyStrokeMode|", BorderOffset = "UDim|", BorderStrokePosition = "#BorderStrokePosition|", Color = "Color3|", Enabled = "boolean|", LineJoinMode = "#LineJoinMode|", StrokeSizingMode = "#StrokeSizingMode|", Thickness = "number|", Transparency = "number|", ZIndex = "number|" },
	defaults = { ApplyStrokeMode = "Contextual", BorderOffset = "0,0", BorderStrokePosition = "Outer", ClassName = "UIStroke", Color = "0,0,0", Enabled = "true", LineJoinMode = "Round", Name = "UIStroke", Sandboxed = "false", SourceAssetId = "-1", StrokeSizingMode = "FixedSize", Thickness = "1", Transparency = "0", ZIndex = "1" },
}
classes.UITableLayout = {
	base = "UIGridStyleLayout", create = true, service = false,
	props = { FillEmptySpaceColumns = "boolean|", FillEmptySpaceRows = "boolean|", MajorAxis = "#TableMajorAxis|", Padding = "UDim2|" },
	defaults = { ClassName = "UITableLayout", FillDirection = "Vertical", FillEmptySpaceColumns = "false", FillEmptySpaceRows = "false", HorizontalAlignment = "Left", MajorAxis = "RowMajor", Name = "UITableLayout", Padding = "0,0,0,0", Sandboxed = "false", SortOrder = "Name", SourceAssetId = "-1", VerticalAlignment = "Top" },
}
classes.UITextSizeConstraint = {
	base = "UIConstraint", create = true, service = false,
	props = { MaxTextSize = "number|", MinTextSize = "number|" },
	defaults = { ClassName = "UITextSizeConstraint", MaxTextSize = "100", MinTextSize = "1", Name = "UITextSizeConstraint", Sandboxed = "false", SourceAssetId = "-1" },
}
classes.UnionOperation = {
	base = "PartOperation", create = true, service = false,
	defaults = { ClassName = "UnionOperation", Name = "UnionOperation" },
}
classes.UnreliableRemoteEvent = {
	base = "BaseRemoteEvent", create = true, service = false,
	methods = { FireAllClients = "Tuple|", FireClient = "@Player,Tuple|", FireServer = "Tuple|" },
	events = { OnClientEvent = "", OnServerEvent = "" },
	defaults = { ClassName = "UnreliableRemoteEvent", Name = "UnreliableRemoteEvent", Sandboxed = "false", SourceAssetId = "-1" },
}
classes.UserInputService = {
	base = "Instance", create = false, service = true,
	methods = { CreateVirtualInput = "@Instance?|", CreateVirtualInputForPluginGuiId = "string|s", GamepadSupports = "#UserInputType,#KeyCode|", GetConnectedGamepads = "|", GetDeviceAcceleration = "|", GetDeviceGravity = "|", GetDeviceLevel = "|s", GetDeviceRotation = "|", GetDeviceType = "|s", GetFocusedTextBox = "|", GetGamepadConnected = "#UserInputType|", GetGamepadState = "#UserInputType|", GetImageForKeyCode = "#KeyCode|", GetKeysPressed = "|", GetLastInputType = "|", GetMouseButtonsPressed = "|", GetMouseDelta = "|", GetMouseLocation = "|", GetNavigationGamepads = "|", GetPasteText = "|s", GetPlatform = "|s", GetStringForKeyCode = "#KeyCode,#KeyCodeStringFormat?|", GetSupportedGamepadKeyCodes = "#UserInputType|", GetUserCFrame = "#UserCFrame|d", IsGamepadButtonDown = "#UserInputType,#KeyCode|", IsKeyDown = "#KeyCode|", IsMouseButtonPressed = "#UserInputType|", IsNavigationGamepad = "#UserInputType|", RecenterUserHeadCFrame = "|", SendAppUISizes = "Vector2,Vector2,Vector2,Vector2|s", SetNavigationGamepad = "#UserInputType,boolean|" },
	events = { DeviceAccelerationChanged = "", DeviceGravityChanged = "", DeviceRotationChanged = "", GamepadConnected = "", GamepadDisconnected = "", InputBegan = "", InputChanged = "", InputEnded = "", JumpRequest = "", LastInputTypeChanged = "", PointerAction = "", StatusBarTapped = "s", TextBoxFocusReleased = "", TextBoxFocused = "", TouchDrag = "", TouchEnded = "", TouchLongPress = "", TouchMoved = "", TouchPan = "", TouchPinch = "", TouchRotate = "", TouchStarted = "", TouchSwipe = "", TouchTap = "", TouchTapInWorld = "", UserCFrameChanged = "d", WindowFocusReleased = "", WindowFocused = "" },
	props = { AccelerometerEnabled = "boolean|nr", BottomBarSize = "Vector2|swnr", GamepadEnabled = "boolean|nr", GyroscopeEnabled = "boolean|nr", KeyboardEnabled = "boolean|nr", LegacyInputEventsEnabled = "boolean|swd", ModalEnabled = "boolean|d", MouseBehavior = "#MouseBehavior|", MouseDeltaSensitivity = "number|n", MouseEnabled = "boolean|nr", MouseIcon = "ContentId|", MouseIconContent = "Content|", MouseIconEnabled = "boolean|", NavBarSize = "Vector2|swnr", OnScreenKeyboardAnimationDuration = "number|swnr", OnScreenKeyboardPosition = "Vector2|nr", OnScreenKeyboardSize = "Vector2|nr", OnScreenKeyboardVisible = "boolean|nr", OverrideMouseIconBehavior = "#OverrideMouseIconBehavior|sw", PreferredInput = "#PreferredInput|nr", RightBarSize = "Vector2|swnr", StatusBarSize = "Vector2|swnr", TouchEnabled = "boolean|nr", TouchScreenEnabled = "boolean|swnr", UserHeadCFrame = "CFrame|ndr", VREnabled = "boolean|nr" },
	defaults = { ClassName = "UserInputService", Name = "UserInputService" },
}
classes.UserService = {
	base = "Instance", create = false, service = true,
	methods = { GetUserFromGlobalUserIdAsync = "number|y", GetUserInfosByUserIdsAsync = "Array|y" },
	defaults = { ClassName = "UserService", Name = "UserService" },
}
classes.VRService = {
	base = "Instance", create = false, service = true,
	methods = { GetTouchpadMode = "#VRTouchpad|", GetUserCFrame = "#UserCFrame|", GetUserCFrameEnabled = "#UserCFrame|", IsMaquettes = "|s", IsVRAppBuild = "|s", RecenterUserHeadCFrame = "|", RequestNavigation = "CFrame,#UserCFrame|", SetTouchpadMode = "#VRTouchpad,#VRTouchpadMode|" },
	events = { LaserPointerTriggered = "s", NavigationRequested = "", TouchpadModeChanged = "", UserCFrameChanged = "", UserCFrameEnabled = "" },
	props = { AutomaticScaling = "#VRScaling|", AvatarGestures = "boolean|", ControllerModels = "#VRControllerModelMode|", DidPointerHit = "boolean|swnr", FadeOutViewOnCollision = "boolean|", GuiInputUserCFrame = "#UserCFrame|n", LaserDistance = "number|swnr", LaserPointer = "#VRLaserPointerMode|", PointerHitCFrame = "CFrame|swnr", PresentationMode = "#VRPresentationMode|swnr", QuestASWState = "boolean|swn", QuestDisplayRefreshRate = "number|swn", ThirdPersonFollowCamEnabled = "boolean|nr", VRDeviceAvailable = "boolean|swnr", VRDeviceName = "string|swnr", VREnabled = "boolean|nr", VRSessionActive = "boolean|swnr", VRSessionState = "#VRSessionState|swnr" },
	defaults = { AutomaticScaling = "World", AvatarGestures = "false", ClassName = "VRService", ControllerModels = "Transparent", FadeOutViewOnCollision = "true", LaserPointer = "Pointer", Name = "VRService", Sandboxed = "false", SourceAssetId = "-1" },
}
classes.ValueBase = {
	base = "Instance", create = false, service = false,
	defaults = { ClassName = "ValueBase", Name = "ValueBase" },
}
classes.Vector3Value = {
	base = "ValueBase", create = true, service = false,
	events = { Changed = "", changed = "d" },
	props = { Value = "Vector3|" },
	defaults = { ClassName = "Vector3Value", Name = "Vector3Value", Sandboxed = "false", SourceAssetId = "-1", Value = "0,0,0" },
}
classes.VectorForce = {
	base = "Constraint", create = true, service = false,
	props = { ApplyAtCenterOfMass = "boolean|", Force = "Vector3|", RelativeTo = "#ActuatorRelativeTo|" },
	defaults = { ApplyAtCenterOfMass = "false", ClassName = "VectorForce", Color = "23", Enabled = "true", Force = "1000,0,0", Name = "VectorForce", RelativeTo = "Attachment0", Sandboxed = "false", SourceAssetId = "-1", Visible = "false" },
}
classes.VehicleSeat = {
	base = "BasePart", create = true, service = false,
	methods = { Sit = "@Instance|" },
	props = { AreHingesDetected = "number|nr", Disabled = "boolean|", HeadsUpDisplay = "boolean|", MaxSpeed = "number|", Occupant = "@Humanoid|nr", Steer = "number|n", SteerFloat = "number|", Throttle = "number|n", ThrottleFloat = "number|", Torque = "number|", TurnSpeed = "number|" },
	defaults = { Anchored = "false", AudioCanCollide = "true", BackParamA = "-0.5", BackParamB = "0.5", BackSurface = "Smooth", BackSurfaceInput = "NoInput", BottomParamA = "-0.5", BottomParamB = "0.5", BottomSurface = "Inlet", BottomSurfaceInput = "NoInput", CFrame = "0,0,0,1,0,0,0,1,0,0,0,1", CanCollide = "true", CanQuery = "true", CanTouch = "true", CastShadow = "true", ClassName = "VehicleSeat", CollisionGroup = "Default", CollisionGroupId = "0", Color = "0.639216,0.635294,0.647059", Disabled = "false", EnableFluidForces = "true", FrontParamA = "-0.5", FrontParamB = "0.5", FrontSurface = "Smooth", FrontSurfaceInput = "NoInput", HeadsUpDisplay = "true", LeftParamA = "-0.5", LeftParamB = "0.5", LeftSurface = "Smooth", LeftSurfaceInput = "NoInput", Locked = "false", Massless = "false", Material = "Plastic", MaterialVariant = "", MaxSpeed = "25", Name = "VehicleSeat", PivotOffset = "0,0,0,1,0,0,0,1,0,0,0,1", Reflectance = "0", RightParamA = "-0.5", RightParamB = "0.5", RightSurface = "Smooth", RightSurfaceInput = "NoInput", RootPriority = "0", RotVelocity = "0,0,0", Sandboxed = "false", Size = "4,1.2,2", SourceAssetId = "-1", Steer = "0", SteerFloat = "0", Throttle = "0", ThrottleFloat = "0", TopParamA = "-0.5", TopParamB = "0.5", TopSurface = "Studs", TopSurfaceInput = "NoInput", Torque = "10", Transparency = "0", TurnSpeed = "1", Velocity = "0,0,0" },
}
classes.VideoFrame = {
	base = "GuiObject", create = true, service = false,
	methods = { Pause = "|", Play = "|", SetStudioPreview = "boolean|s" },
	events = { DidLoop = "", Ended = "", Loaded = "", Paused = "", Played = "", SubtitlesChanged = "" },
	props = { InternalVideoUsage = "#InternalVideoUsage|", InternalVideoUsageLabel = "string|", IsLoaded = "boolean|nr", Looped = "boolean|", MaximumResolution = "#VideoSampleSize|", Playing = "boolean|n", Resolution = "Vector2|nr", RollOffMaxDistance = "number|", RollOffMinDistance = "number|", RollOffMode = "#RollOffMode|", TimeLength = "number|nr", TimePosition = "number|n", Video = "ContentId|", VideoContent = "Content|", Volume = "number|" },
	defaults = { Active = "false", AnchorPoint = "0,0", AutoLocalize = "true", AutomaticSize = "None", BackgroundColor3 = "0.639216,0.635294,0.647059", BackgroundTransparency = "0", BorderColor3 = "0.105882,0.164706,0.207843", BorderMode = "Outline", BorderSizePixel = "1", ClassName = "VideoFrame", ClipsDescendants = "false", Draggable = "false", Interactable = "true", LayoutOrder = "0", Looped = "false", Name = "VideoFrame", Playing = "false", Position = "0,0,0,0", Rotation = "0", Sandboxed = "false", Selectable = "false", SelectionBehaviorDown = "Escape", SelectionBehaviorLeft = "Escape", SelectionBehaviorRight = "Escape", SelectionBehaviorUp = "Escape", SelectionGroup = "false", SelectionOrder = "0", Size = "0,0,0,0", SizeConstraint = "RelativeXY", SourceAssetId = "-1", TimePosition = "0", Visible = "true", Volume = "1", ZIndex = "1" },
}
classes.ViewportFrame = {
	base = "GuiObject", create = true, service = false,
	methods = { CaptureSnapshotAsync = "|sy" },
	props = { Ambient = "Color3|", CurrentCamera = "@Camera|n", ImageColor3 = "Color3|", ImageTransparency = "number|", IsMirrored = "boolean|swn", LightColor = "Color3|", LightDirection = "Vector3|" },
	defaults = { Active = "false", Ambient = "0.784314,0.784314,0.784314", AnchorPoint = "0,0", AutoLocalize = "true", AutomaticSize = "None", BackgroundColor3 = "0.639216,0.635294,0.647059", BackgroundTransparency = "0", BorderColor3 = "0.105882,0.164706,0.207843", BorderMode = "Outline", BorderSizePixel = "1", ClassName = "ViewportFrame", ClipsDescendants = "false", Draggable = "false", ImageColor3 = "1,1,1", ImageTransparency = "0", Interactable = "true", LayoutOrder = "0", LightColor = "0.54902,0.54902,0.54902", LightDirection = "-1,-1,-1", Name = "ViewportFrame", Position = "0,0,0,0", Rotation = "0", Sandboxed = "false", Selectable = "false", SelectionBehaviorDown = "Escape", SelectionBehaviorLeft = "Escape", SelectionBehaviorRight = "Escape", SelectionBehaviorUp = "Escape", SelectionGroup = "false", SelectionOrder = "0", Size = "0,0,0,0", SizeConstraint = "RelativeXY", SourceAssetId = "-1", Visible = "true", ZIndex = "1" },
}
classes.WedgePart = {
	base = "FormFactorPart", create = true, service = false,
	defaults = { Anchored = "false", AudioCanCollide = "true", BackParamA = "-0.5", BackParamB = "0.5", BackSurface = "Smooth", BackSurfaceInput = "NoInput", BottomParamA = "-0.5", BottomParamB = "0.5", BottomSurface = "Inlet", BottomSurfaceInput = "NoInput", CFrame = "0,0,0,1,0,0,0,1,0,0,0,1", CanCollide = "true", CanQuery = "true", CanTouch = "true", CastShadow = "true", ClassName = "WedgePart", CollisionGroup = "Default", CollisionGroupId = "0", Color = "0.639216,0.635294,0.647059", EnableFluidForces = "true", FormFactor = "Brick", FrontParamA = "-0.5", FrontParamB = "0.5", FrontSurface = "Smooth", FrontSurfaceInput = "NoInput", LeftParamA = "-0.5", LeftParamB = "0.5", LeftSurface = "Smooth", LeftSurfaceInput = "NoInput", Locked = "false", Massless = "false", Material = "Plastic", MaterialVariant = "", Name = "WedgePart", PivotOffset = "0,0,0,1,0,0,0,1,0,0,0,1", Reflectance = "0", RightParamA = "-0.5", RightParamB = "0.5", RightSurface = "Smooth", RightSurfaceInput = "NoInput", RootPriority = "0", RotVelocity = "0,0,0", Sandboxed = "false", Size = "4,1.2,2", SourceAssetId = "-1", TopParamA = "-0.5", TopParamB = "0.5", TopSurface = "Smooth", TopSurfaceInput = "NoInput", Transparency = "0", Velocity = "0,0,0" },
}
classes.Weld = {
	base = "JointInstance", create = true, service = false,
	props = { EnableSkinning = "boolean|sw" },
	defaults = { C0 = "0,0,0,1,0,0,0,1,0,0,0,1", C1 = "0,0,0,1,0,0,0,1,0,0,0,1", ClassName = "Weld", Enabled = "true", Name = "Weld", Sandboxed = "false", SourceAssetId = "-1" },
}
classes.WeldConstraint = {
	base = "Instance", create = true, service = false,
	props = { Active = "boolean|nr", Enabled = "boolean|n", Part0 = "@BasePart|n", Part1 = "@BasePart|n" },
	defaults = { ClassName = "WeldConstraint", Name = "WeldConstraint", Sandboxed = "false", SourceAssetId = "-1" },
}
classes.WireframeHandleAdornment = {
	base = "HandleAdornment", create = true, service = false,
	methods = { AddLine = "Vector3,Vector3|", AddLines = "Array|", AddPath = "Array,boolean|", AddText = "Vector3,string,number?|", Clear = "|" },
	props = { Scale = "Vector3|", Thickness = "number|" },
	defaults = { AdornCullingMode = "Automatic", AlwaysOnTop = "false", CFrame = "0,0,0,1,0,0,0,1,0,0,0,1", ClassName = "WireframeHandleAdornment", Color3 = "0.0509804,0.411765,0.67451", Name = "WireframeHandleAdornment", Sandboxed = "false", Scale = "1,1,1", SizeRelativeOffset = "0,0,0", SourceAssetId = "-1", Thickness = "1", Transparency = "0", Visible = "true", ZIndex = "-1" },
}
classes.Workspace = {
	base = "WorldRoot", create = false, service = true,
	methods = { ApplyRecommendedStreamingSettings = "|s", BreakJoints = "Instances|sd", CalculateJumpDistance = "number,number,number|s", CalculateJumpHeight = "number,number|s", CalculateJumpPower = "number,number|s", ExperimentalSolverIsEnabled = "|s", GetNumAwakeParts = "|", GetPhysicsThrottling = "|", GetRealPhysicsFPS = "|", GetServerTimeNow = "|", JoinToOutsiders = "Instances,#JointCreationMode|", MakeJoints = "Instances|sd", PGSIsEnabled = "|", SetAvatarUnificationMode = "#AvatarUnificationMode|s", SetMeshPartHeadsAndAccessories = "#MeshPartHeadsAndAccessories|s", SetPhysicsThrottleEnabled = "boolean|s", UnjoinFromOutsiders = "Instances|", ZoomToExtents = "|s" },
	events = { PersistentLoaded = "" },
	props = { AirDensity = "number|", AirTurbulenceIntensity = "number|", AllowThirdPartySales = "boolean|n", AuthorityMode = "#AuthorityMode|", AvatarUnificationMode = "#AvatarUnificationMode|x", ClientAnimatorThrottling = "#ClientAnimatorThrottlingMode|", CurrentCamera = "@Camera|n", DistributedGameTime = "number|n", EnableSLIMAvatars = "#RolloutState|x", ExpandedTerrain = "#RolloutState|x", FallHeightEnabled = "boolean|", FallenPartsDestroyHeight = "number|", FilteringEnabled = "boolean|wnd", FluidForces = "#FluidForces|x", GlobalWind = "Vector3|", Gravity = "number|", IKControlConstraintSupport = "#IKControlConstraintSupport|x", ImprovedPhysicsReplication = "#RolloutState|x", InputSinkEnabled = "#RolloutState|sw", InsertPoint = "Vector3|n", InterpolationThrottling = "#InterpolationThrottlingMode|wnd", LayeredClothingCacheOptimizations = "#RolloutState|x", LuauTypeCheckMode = "#LuauTypeCheckMode|", MapTVRemoteToGamepadKeycodes = "#RolloutState|x", MeshPartHeadsAndAccessories = "#MeshPartHeadsAndAccessories|x", MeshStreamingAndImprovedLods = "#RolloutState|x", ModelStreamingBehavior = "#ModelStreamingBehavior|x", NextGenerationPhysicsSolver = "#RolloutState|", NextGenerationReplication = "#RolloutState|x", NextGenerationReplicationAlias = "#RolloutState|swnx", ParticlesUseDynamicWind = "#RolloutState|x", PathfindingUseImprovedSearch = "#PathfindingUseImprovedSearch|x", PhysicsSteppingMethod = "#PhysicsSteppingMethod|x", PlayerCharacterDestroyBehavior = "#PlayerCharacterDestroyBehavior|x", PlayerScriptsUseInputActionSystem = "#RolloutState|sw", PlayerScriptsUseInputActionSystemAlias = "#RolloutState|swnx", PredictiveStreamingMode = "#PredictiveStreamingMode|", RejectCharacterDeletions = "#RejectCharacterDeletions|x", RenderingCacheOptimizations = "#RenderingCacheOptimizationMode|x", ReplicationFrequency = "#ReplicationMode|", ReplicationThroughput = "#ReplicationMode|", Retargeting = "#AnimatorRetargetingMode|", SandboxedInstanceMode = "#SandboxedInstanceMode|x", SignalBehavior = "#SignalBehavior|x", SignalBehaviorAlias = "#SignalBehavior|swnx", StreamOutBehavior = "#StreamOutBehavior|", StreamingAdaptiveRadius = "boolean|", StreamingEnabled = "boolean|", StreamingEnabledAlias = "boolean|swnx", StreamingIntegrityMode = "#StreamingIntegrityMode|", StreamingMinRadius = "number|", StreamingTargetRadius = "number|", Terrain = "@Terrain|nr", TouchEventsUseCollisionGroups = "#RolloutState|x", TouchesUseCollisionGroups = "boolean|x", UseFixedSimulation = "#RolloutState|x", UseFixedSimulationAlias = "#RolloutState|swnx", UseNewLuauTypeSolver = "#RolloutState|x", ValidateEnabledProximityPrompt = "#RolloutState|x" },
	defaults = { AirDensity = "0.0012", AirTurbulenceIntensity = "0", AllowThirdPartySales = "false", AuthorityMode = "Automatic", AvatarUnificationMode = "Default", ClassName = "Workspace", ClientAnimatorThrottling = "Default", DistributedGameTime = "0", FallHeightEnabled = "true", FallenPartsDestroyHeight = "-500", FluidForces = "Default", GlobalWind = "0,0,0", Gravity = "196.2", IKControlConstraintSupport = "Default", LuauTypeCheckMode = "NoCheck", MeshPartHeadsAndAccessories = "Default", ModelStreamingBehavior = "Default", Name = "Workspace", PathfindingUseImprovedSearch = "Default", PhysicsSteppingMethod = "Default", PlayerCharacterDestroyBehavior = "Default", RejectCharacterDeletions = "Default", RenderingCacheOptimizations = "Default", Retargeting = "Default", SandboxedInstanceMode = "Default", SignalBehavior = "Default", StreamOutBehavior = "Default", StreamingEnabled = "false", StreamingIntegrityMode = "Default", StreamingMinRadius = "64", StreamingTargetRadius = "1024", TouchEventsUseCollisionGroups = "Default", TouchesUseCollisionGroups = "false", UseNewLuauTypeSolver = "Default" },
}
classes.WorldModel = {
	base = "WorldRoot", create = true, service = false,
	props = { UseWorkspaceCollisionGroups = "boolean|" },
	defaults = { ClassName = "WorldModel", Name = "WorldModel" },
}
classes.WorldRoot = {
	base = "Model", create = false, service = false,
	methods = { ArePartsTouchingOthers = "Instances,number?|", Blockcast = "CFrame,Vector3,Vector3,RaycastParams?|", BulkMoveTo = "Instances,Array,#BulkMoveMode?|", CacheCurrentTerrain = "string,Vector3,number|s", ClearCachedTerrain = "string|s", CollisionGroupSetCollidable = "string,string,boolean|", CollisionGroupsAreCollidable = "string,string|", FindPartOnRay = "Ray,@Instance?,boolean?,boolean?|d", FindPartOnRayWithIgnoreList = "Ray,Instances,boolean?,boolean?|d", FindPartOnRayWithWhitelist = "Ray,Instances,boolean?|d", FindPartsInRegion3 = "Region3,@Instance?,number?|d", FindPartsInRegion3WithIgnoreList = "Region3,Instances,number?|d", FindPartsInRegion3WithWhiteList = "Region3,Instances,number?|d", GetAwakeContactNormals = "|s", GetAwakeContactParts = "|s", GetAwakeContactPositions = "|s", GetAwakeRootParts = "|s", GetMaxCollisionGroups = "|", GetPartBoundsInBox = "CFrame,Vector3,OverlapParams?|", GetPartBoundsInRadius = "Vector3,number,OverlapParams?|", GetPartsInPart = "@BasePart,OverlapParams?|", GetRegisteredCollisionGroups = "|", IKMoveTo = "@BasePart,CFrame,number?,number?,#IKCollisionsMode?|s", IsCollisionGroupRegistered = "string|", IsRegion3Empty = "Region3,@Instance?|d", IsRegion3EmptyWithIgnoreList = "Region3,Instances|d", Raycast = "Vector3,Vector3,RaycastParams?|", RaycastCachedTerrain = "string,Vector3,Vector3,boolean|s", RegisterCollisionGroup = "string|", RenameCollisionGroup = "string,string|", SetInsertPoint = "Vector3|s", Shapecast = "@BasePart,Vector3,RaycastParams?,CoordinateFrame?,Vector3?|", Simulate = "number|s", Spherecast = "Vector3,number,Vector3,RaycastParams?|", StepPhysics = "number,Instances?|s", UnregisterCollisionGroup = "string|", findPartOnRay = "Ray,@Instance?,boolean?,boolean?|d", findPartsInRegion3 = "Region3,@Instance?,number?|d" },
	props = { AutoSimulate = "boolean|sw", GravityDirection = "Vector3|sw", PhysicsStepTime = "number|swnr", SimulationRate = "number|sw", Wind = "number|sw", WindDirection = "Vector3|sw" },
	defaults = { ClassName = "WorldRoot", Name = "WorldRoot" },
}
classes.WrapLayer = {
	base = "BaseWrap", create = true, service = false,
	methods = { BeginReferenceFaceBindingPreview = "|s", CancelReferenceFaceBindingPreview = "number|s", PreviewReferenceFaceBindingBatch = "number,Array|s" },
	props = { AutoSkin = "#WrapLayerAutoSkin|", BindOffset = "CFrame|", Color = "Color3|nx", DebugMode = "#WrapLayerDebugMode|nx", Enabled = "boolean|", MaxSize = "Vector3|sw", NonUniformScaleContent = "Content|", Offset = "Vector3|sw", Order = "number|", Puffiness = "number|d", ReferenceMeshContent = "Content|", ReferenceMeshId = "ContentId|", ReferenceOrigin = "CFrame|", ReferenceOriginWorld = "CFrame|nr", RotateUniformScaleContent = "Content|", ShrinkFactor = "number|wd", TargetShaping = "number|", UniformScaleContent = "Content|" },
	defaults = { AutoSkin = "Disabled", BindOffset = "0,0,0,1,0,0,0,1,0,0,0,1", CageOrigin = "0,0,0,1,0,0,0,1,0,0,0,1", ClassName = "WrapLayer", Enabled = "true", HSRAssetId = "", ImportOrigin = "0,0,0,1,0,0,0,1,0,0,0,1", Name = "WrapLayer", Order = "1", Puffiness = "1", ReferenceOrigin = "0,0,0,1,0,0,0,1,0,0,0,1", Sandboxed = "false", ShrinkFactor = "0", SourceAssetId = "-1" },
}
classes.WrapTarget = {
	base = "BaseWrap", create = true, service = false,
	methods = { CreateTextureInCageSpaceAsync = "@EditableImage,Dictionary?|y", CreateTextureInTargetSpaceAsync = "@EditableImage,@WrapTextureTransfer|y" },
	props = { Color = "Color3|nx", DebugMode = "#WrapTargetDebugMode|nx", Stiffness = "number|d" },
	defaults = { CageOrigin = "0,0,0,1,0,0,0,1,0,0,0,1", ClassName = "WrapTarget", HSRAssetId = "", ImportOrigin = "0,0,0,1,0,0,0,1,0,0,0,1", Name = "WrapTarget", Sandboxed = "false", SourceAssetId = "-1", Stiffness = "0" },
}
local enums: { [string]: { [string]: number } } = {}
enums.AccessoryType = { Unknown = 0, Hat = 1, Hair = 2, Face = 3, Neck = 4, Shoulder = 5, Front = 6, Back = 7, Waist = 8, TShirt = 9, Shirt = 10, Pants = 11, Jacket = 12, Sweater = 13, Shorts = 14, LeftShoe = 15, RightShoe = 16, DressSkirt = 17, Eyebrow = 18, Eyelash = 19 }
enums.ActuatorRelativeTo = { Attachment0 = 0, Attachment1 = 1, World = 2 }
enums.ActuatorType = { None = 0, Motor = 1, Servo = 2 }
enums.AdornCullingMode = { Automatic = 0, Never = 1 }
enums.AdornShading = { Default = 0, Shaded = 1, XRay = 2, XRayShaded = 3, AlwaysOnTop = 4 }
enums.AgeCheckStatus = { Unchecked = 0, Checked = 1 }
enums.AlignType = { Parallel = 0, Perpendicular = 1, PrimaryAxisParallel = 2, PrimaryAxisPerpendicular = 3, PrimaryAxisLookAt = 4, AllAxes = 5 }
enums.AlphaMode = { Overlay = 0, Transparency = 1, TintMask = 2, Opaque = 3 }
enums.AnalyticsEconomyAction = { Default = 0, Acquire = 1, Spend = 2 }
enums.AnalyticsEconomyFlowType = { Sink = 0, Source = 1 }
enums.AnalyticsLogLevel = { Trace = 0, Debug = 1, Information = 2, Warning = 3, Error = 4, Fatal = 5 }
enums.AnalyticsProgressionStatus = { Default = 0, Begin = 1, Complete = 2, Abandon = 3, Fail = 4 }
enums.AnalyticsProgressionType = { Custom = 0, Start = 1, Fail = 2, Complete = 3 }
enums.AnimationNodeType = { InvalidNode = 0, AddNode = 1, OverNode = 2, Blend1DNode = 3, Blend2DNode = 4, ClipNode = 5, GraphOutput = 6, MaskNode = 7, PrioritySelectNode = 8, RandomSequenceNode = 9, SelectNode = 10, SequenceNode = 11, SpeedNode = 12, SubtractNode = 13, OneShotNode = 14, CompositeNode = 15, StateMachineNode = 16 }
enums.AnimationPriority = { Idle = 0, Movement = 1, Action = 2, Action2 = 3, Action3 = 4, Action4 = 5, Core = 1000 }
enums.AnimationValueNodeType = { Invalid = 0, Expression = 1, FeatureMatching = 2 }
enums.AnimatorRetargetingMode = { Default = 0, Disabled = 1, Enabled = 2 }
enums.ApplyStrokeMode = { Contextual = 0, Border = 1 }
enums.AspectType = { FitWithinMaxSize = 0, ScaleWithParentSize = 1 }
enums.AssetFetchStatus = { Success = 0, Failure = 1, None = 2, Loading = 3, TimedOut = 4 }
enums.AssetRepresentation = { FullLength = 0, ShortPreview = 1 }
enums.AssetType = { Image = 1, TShirt = 2, Audio = 3, Mesh = 4, Lua = 5, Hat = 8, Place = 9, Model = 10, Shirt = 11, Pants = 12, Decal = 13, Head = 17, Face = 18, Gear = 19, Badge = 21, Animation = 24, Torso = 27, RightArm = 28, LeftArm = 29, LeftLeg = 30, RightLeg = 31, Package = 32, GamePass = 34, Plugin = 38, MeshPart = 40, HairAccessory = 41, FaceAccessory = 42, NeckAccessory = 43, ShoulderAccessory = 44, FrontAccessory = 45, BackAccessory = 46, WaistAccessory = 47, ClimbAnimation = 48, DeathAnimation = 49, FallAnimation = 50, IdleAnimation = 51, JumpAnimation = 52, RunAnimation = 53, SwimAnimation = 54, WalkAnimation = 55, PoseAnimation = 56, EarAccessory = 57, EyeAccessory = 58, EmoteAnimation = 61, Video = 62, TShirtAccessory = 64, ShirtAccessory = 65, PantsAccessory = 66, JacketAccessory = 67, SweaterAccessory = 68, ShortsAccessory = 69, LeftShoeAccessory = 70, RightShoeAccessory = 71, DressSkirtAccessory = 72, FontFamily = 73, EyebrowAccessory = 76, EyelashAccessory = 77, MoodAnimation = 78, DynamicHead = 79, FaceMakeup = 88, LipMakeup = 89, EyeMakeup = 90, AvatarBackground = 92, TextDocument = 93, AnimatedImage = 95, ComputeFunction = 96, SpawnEffect = 97 }
enums.AssetTypeVerification = { Default = 1, ClientOnly = 2, Always = 3 }
enums.AuthorityMode = { Server = 0, Automatic = 1 }
enums.AutomaticSize = { None = 0, X = 1, Y = 2, XY = 3 }
enums.AvatarSettingsAppearanceMode = { PlayerChoice = 0, CustomParts = 1, CustomBody = 2 }
enums.AvatarSettingsBuildMode = { PlayerChoice = 0, CustomBuild = 1 }
enums.AvatarSettingsClothingMode = { PlayerChoice = 0, CustomLimit = 1 }
enums.AvatarSettingsCustomBodyType = { AvatarReference = 0, BundleId = 1 }
enums.AvatarSettingsCustomClothingMode = { PlayerChoice = 0, CustomClothing = 1 }
enums.AvatarSettingsScaleMode = { PlayerChoice = 0, CustomScale = 1 }
enums.AvatarUnificationMode = { Default = 0, Disabled = 1, Enabled = 2 }
enums.BinType = { Script = 0, GameTool = 1, Grab = 2, Clone = 3, Hammer = 4 }
enums.BodyPart = { Head = 0, Torso = 1, LeftArm = 2, RightArm = 3, LeftLeg = 4, RightLeg = 5 }
enums.BodyPartR15 = { Head = 0, UpperTorso = 1, LowerTorso = 2, LeftFoot = 3, LeftLowerLeg = 4, LeftUpperLeg = 5, RightFoot = 6, RightLowerLeg = 7, RightUpperLeg = 8, LeftHand = 9, LeftLowerArm = 10, LeftUpperArm = 11, RightHand = 12, RightLowerArm = 13, RightUpperArm = 14, RootPart = 15, Unknown = 17 }
enums.BorderMode = { Outline = 0, Middle = 1, Inset = 2 }
enums.BorderStrokePosition = { Outer = 0, Center = 1, Inner = 2 }
enums.BulkMoveMode = { FireAllEvents = 0, FireCFrameChanged = 1 }
enums.ButtonStyle = { Custom = 0, RobloxButtonDefault = 1, RobloxButton = 2, RobloxRoundButton = 3, RobloxRoundDefaultButton = 4, RobloxRoundDropdownButton = 5 }
enums.CageType = { Inner = 0, Outer = 1 }
enums.CameraMode = { Classic = 0, LockFirstPerson = 1 }
enums.CameraPanMode = { Classic = 0, EdgeBump = 1 }
enums.CameraType = { Fixed = 0, Attach = 1, Watch = 2, Track = 3, Follow = 4, Custom = 5, Scriptable = 6, Orbital = 7 }
enums.CellBlock = { Solid = 0, VerticalWedge = 1, CornerWedge = 2, InverseCornerWedge = 3, HorizontalWedge = 4 }
enums.CellMaterial = { Empty = 0, Grass = 1, Sand = 2, Brick = 3, Granite = 4, Asphalt = 5, Iron = 6, Aluminum = 7, Gold = 8, WoodPlank = 9, WoodLog = 10, Gravel = 11, CinderBlock = 12, MossyStone = 13, Cement = 14, RedPlastic = 15, BluePlastic = 16, Water = 17 }
enums.CellOrientation = { NegZ = 0, X = 1, Z = 2, NegX = 3 }
enums.CenterDialogType = { UnsolicitedDialog = 1, PlayerInitiatedDialog = 2, ModalDialog = 3, QuitDialog = 4 }
enums.CharacterControlMode = { Default = 0, Legacy = 1, NoCharacterController = 2, LuaCharacterController = 3 }
enums.ChatCallbackType = { OnCreatingChatWindow = 1, OnClientSendingMessage = 2, OnClientFormattingMessage = 3, OnServerReceivingMessage = 17 }
enums.ChatColor = { Blue = 0, Green = 1, Red = 2, White = 3 }
enums.ChatMode = { Menu = 0, TextAndMenu = 1 }
enums.ChatRestrictionStatus = { Unknown = 0, NotRestricted = 1, Restricted = 2 }
enums.ChatStyle = { Classic = 0, Bubble = 1, ClassicAndBubble = 2 }
enums.ChatVersion = { LegacyChatService = 0, TextChatService = 1 }
enums.ClientAnimatorThrottlingMode = { Default = 0, Disabled = 1, Enabled = 2 }
enums.CollisionFidelity = { Default = 0, Hull = 1, Box = 2, PreciseConvexDecomposition = 3, Tunable = 4 }
enums.ComputerCameraMovementMode = { Default = 0, Classic = 1, Follow = 2, Orbital = 3, CameraToggle = 4 }
enums.ComputerMovementMode = { Default = 0, KeyboardMouse = 1, ClickToMove = 2 }
enums.ContentSourceType = { None = 0, Uri = 1, Object = 2, Opaque = 3 }
enums.ContextActionPriority = { Low = 1000, Medium = 2000, High = 3000 }
enums.ContextActionResult = { Sink = 0, Pass = 1 }
enums.CoreGuiType = { PlayerList = 0, Health = 1, Backpack = 2, Chat = 3, All = 4, EmotesMenu = 5, SelfView = 6, Captures = 7, AvatarSwitcher = 8, ExperienceShop = 9 }
enums.CreatorType = { User = 0, Group = 1 }
enums.CurrencyType = { Default = 0, Robux = 1, Tix = 2 }
enums.DataStoreRequestType = { GetAsync = 0, SetIncrementAsync = 1, UpdateAsync = 2, GetSortedAsync = 3, SetIncrementSortedAsync = 4, OnUpdate = 5, ListAsync = 6, GetVersionAsync = 7, RemoveVersionAsync = 8, StandardRead = 9, StandardWrite = 10, StandardList = 11, StandardRemove = 12, OrderedRead = 13, OrderedWrite = 14, OrderedList = 15, OrderedRemove = 16 }
enums.DevCameraOcclusionMode = { Zoom = 0, Invisicam = 1 }
enums.DevComputerCameraMovementMode = { UserChoice = 0, Classic = 1, Follow = 2, Orbital = 3, CameraToggle = 4 }
enums.DevComputerMovementMode = { UserChoice = 0, KeyboardMouse = 1, ClickToMove = 2, Scriptable = 3 }
enums.DevTouchCameraMovementMode = { UserChoice = 0, Classic = 1, Follow = 2, Orbital = 3 }
enums.DevTouchMovementMode = { UserChoice = 0, Thumbstick = 1, DPad = 2, Thumbpad = 3, ClickToMove = 4, Scriptable = 5, DynamicThumbstick = 6 }
enums.DeveloperMemoryTag = { Internal = 0, HttpCache = 1, Instances = 2, Signals = 3, LuaHeap = 4, Script = 5, PhysicsCollision = 6, BaseParts = 7, GraphicsSolidModels = 8, GraphicsMeshParts = 10, GraphicsParticles = 11, GraphicsParts = 12, GraphicsSpatialHash = 13, GraphicsTerrain = 14, GraphicsTexture = 15, GraphicsTextureCharacter = 16, Sounds = 17, StreamingSounds = 18, TerrainVoxels = 19, Gui = 21, Animation = 22, Navigation = 23, GeometryCSG = 24, GraphicsSlimModels = 25 }
enums.DialogBehaviorType = { SinglePlayer = 0, MultiplePlayers = 1 }
enums.DialogPurpose = { Quest = 0, Help = 1, Shop = 2 }
enums.DialogTone = { Neutral = 0, Friendly = 1, Enemy = 2 }
enums.DisplayScalingMode = { Default = 0, Legacy = 1, Responsive = 2 }
enums.DisplaySize = { Small = 0, Medium = 1, Large = 2 }
enums.DominantAxis = { Width = 0, Height = 1 }
enums.DraggingScrollBar = { None = 0, Horizontal = 1, Vertical = 2 }
enums.EasingDirection = { In = 0, Out = 1, InOut = 2 }
enums.EasingStyle = { Linear = 0, Sine = 1, Back = 2, Quad = 3, Quart = 4, Quint = 5, Bounce = 6, Elastic = 7, Exponential = 8, Circular = 9, Cubic = 10, Bezier = 11, Spring = 12 }
enums.ElasticBehavior = { WhenScrollable = 0, Always = 1, Never = 2 }
enums.ExperienceRatingResult = { Completed = 1, Dismissed = 2, NotAllowed = 3, Failed = 4 }
enums.ExplosionType = { NoCraters = 0, Craters = 1 }
enums.FieldOfViewMode = { Vertical = 0, Diagonal = 1, MaxAxis = 2 }
enums.FillDirection = { Horizontal = 0, Vertical = 1 }
enums.FluidFidelity = { Automatic = 0, UseCollisionGeometry = 1, UsePreciseGeometry = 2 }
enums.FluidForces = { Default = 0, Experimental = 1 }
enums.Font = { Legacy = 0, Arial = 1, ArialBold = 2, SourceSans = 3, SourceSansBold = 4, SourceSansLight = 5, SourceSansItalic = 6, Bodoni = 7, Garamond = 8, Cartoon = 9, Code = 10, Highway = 11, SciFi = 12, Arcade = 13, Fantasy = 14, Antique = 15, SourceSansSemibold = 16, Gotham = 17, GothamMedium = 18, GothamBold = 19, GothamBlack = 20, AmaticSC = 21, Bangers = 22, Creepster = 23, DenkOne = 24, Fondamento = 25, FredokaOne = 26, GrenzeGotisch = 27, IndieFlower = 28, JosefinSans = 29, Jura = 30, Kalam = 31, LuckiestGuy = 32, Merriweather = 33, Michroma = 34, Nunito = 35, Oswald = 36, PatrickHand = 37, PermanentMarker = 38, Roboto = 39, RobotoCondensed = 40, RobotoMono = 41, Sarpanch = 42, SpecialElite = 43, TitilliumWeb = 44, Ubuntu = 45, BuilderSans = 46, BuilderSansMedium = 47, BuilderSansBold = 48, BuilderSansExtraBold = 49, Arimo = 50, ArimoBold = 51, Unknown = 100 }
enums.FontSize = { Size8 = 0, Size9 = 1, Size10 = 2, Size11 = 3, Size12 = 4, Size14 = 5, Size18 = 6, Size24 = 7, Size36 = 8, Size48 = 9, Size28 = 10, Size32 = 11, Size42 = 12, Size60 = 13, Size96 = 14 }
enums.FontStyle = { Normal = 0, Italic = 1 }
enums.FontWeight = { Thin = 100, ExtraLight = 200, Light = 300, Regular = 400, Medium = 500, SemiBold = 600, Bold = 700, ExtraBold = 800, Heavy = 900 }
enums.ForceLimitMode = { Magnitude = 0, PerAxis = 1 }
enums.FormFactor = { Symmetric = 0, Brick = 1, Plate = 2, Custom = 3 }
enums.FrameStyle = { Custom = 0, ChatBlue = 1, RobloxSquare = 2, RobloxRound = 3, ChatGreen = 4, ChatRed = 5, DropShadow = 6 }
enums.FrustumStreamingMode = { Default = 0, Enabled = 1, Disabled = 2, Automatic = 3 }
enums.GameAvatarType = { R6 = 0, R15 = 1, PlayerChoice = 2 }
enums.GearGenreSetting = { AllGenres = 0, MatchingGenreOnly = 1 }
enums.GearType = { MeleeWeapons = 0, RangedWeapons = 1, Explosives = 2, PowerUps = 3, NavigationEnhancers = 4, MusicalInstruments = 5, SocialItems = 6, BuildingTools = 7, Transport = 8 }
enums.Genre = { All = 0, TownAndCity = 1, Fantasy = 2, SciFi = 3, Ninja = 4, Scary = 5, Pirate = 6, Adventure = 7, Sports = 8, Funny = 9, WildWest = 10, War = 11, SkatePark = 12, Tutorial = 13 }
enums.GradientTileMode = { Clamp = 0, Repeat = 1, Mirror = 2 }
enums.GradientType = { Linear = 0, Radial = 1, Conical = 2, Elliptical = 3 }
enums.GuiState = { Idle = 0, Hover = 1, Press = 2, NonInteractable = 3 }
enums.GuiType = { Core = 0, Custom = 1, PlayerNameplates = 2, CustomBillboards = 3, CoreBillboards = 4 }
enums.HighlightDepthMode = { AlwaysOnTop = 0, Occluded = 1 }
enums.HorizontalAlignment = { Center = 0, Left = 1, Right = 2 }
enums.HttpContentType = { ApplicationJson = 0, ApplicationXml = 1, ApplicationUrlEncoded = 2, TextPlain = 3, TextXml = 4 }
enums.HttpRequestType = { Default = 0, MarketplaceService = 2, Players = 7, Chat = 15, Avatar = 16, Analytics = 23, Localization = 25 }
enums.HumanoidCollisionType = { OuterBox = 0, InnerBox = 1 }
enums.HumanoidDisplayDistanceType = { Viewer = 0, Subject = 1, None = 2 }
enums.HumanoidHealthDisplayType = { DisplayWhenDamaged = 0, AlwaysOn = 1, AlwaysOff = 2 }
enums.HumanoidRigType = { R6 = 0, R15 = 1 }
enums.HumanoidStateType = { FallingDown = 0, Ragdoll = 1, GettingUp = 2, Jumping = 3, Swimming = 4, Freefall = 5, Flying = 6, Landed = 7, Running = 8, RunningNoPhysics = 10, StrafingNoPhysics = 11, Climbing = 12, Seated = 13, PlatformStanding = 14, Dead = 15, Physics = 16, None = 18 }
enums.IKCollisionsMode = { NoCollisions = 0, OtherMechanismsAnchored = 1, IncludeContactedMechanisms = 2 }
enums.IKControlConstraintSupport = { Default = 0, Disabled = 1, Enabled = 2 }
enums.InfoType = { Asset = 0, Product = 1, GamePass = 2, Subscription = 3, Bundle = 4 }
enums.InputActionType = { Bool = 0, Direction1D = 1, Direction2D = 2, Direction3D = 3, ViewportPosition = 4, CFrame = 5 }
enums.InputBindingType = { Automatic = 0, Scriptable = 1 }
enums.InputSink = { None = 0, Activate = 1, All = 100 }
enums.InputType = { NoInput = 0, Constant = 12, Sin = 13 }
enums.InternalVideoUsage = { Default = 0, WatchPage = 1, HomeCarousel = 2, FeatureTileAd = 3, InterstitialAd = 4 }
enums.InterpolationThrottlingMode = { Default = 0, Disabled = 1, Enabled = 2 }
enums.ItemLineAlignment = { Automatic = 0, Start = 1, Center = 2, End = 3, Stretch = 4 }
enums.JointCreationMode = { All = 0, Surface = 1, None = 2 }
enums.KeyCode = { None = 0, Backspace = 8, Tab = 9, Clear = 12, Return = 13, Pause = 19, Escape = 27, Space = 32, QuotedDouble = 34, Hash = 35, Dollar = 36, Percent = 37, Ampersand = 38, Quote = 39, LeftParenthesis = 40, RightParenthesis = 41, Asterisk = 42, Plus = 43, Comma = 44, Minus = 45, Period = 46, Slash = 47, Zero = 48, One = 49, Two = 50, Three = 51, Four = 52, Five = 53, Six = 54, Seven = 55, Eight = 56, Nine = 57, Colon = 58, Semicolon = 59, LessThan = 60, Equals = 61, GreaterThan = 62, Question = 63, At = 64, LeftBracket = 91, BackSlash = 92, RightBracket = 93, Caret = 94, Underscore = 95, Backquote = 96, A = 97, B = 98, C = 99, D = 100, E = 101, F = 102, G = 103, H = 104, I = 105, J = 106, K = 107, L = 108, M = 109, N = 110, O = 111, P = 112, Q = 113, R = 114, S = 115, T = 116, U = 117, V = 118, W = 119, X = 120, Y = 121, Z = 122, LeftCurly = 123, Pipe = 124, RightCurly = 125, Tilde = 126, Delete = 127, World0 = 160, World1 = 161, World2 = 162, World3 = 163, World4 = 164, World5 = 165, World6 = 166, World7 = 167, World8 = 168, World9 = 169, World10 = 170, World11 = 171, World12 = 172, World13 = 173, World14 = 174, World15 = 175, World16 = 176, World17 = 177, World18 = 178, World19 = 179, World20 = 180, World21 = 181, World22 = 182, World23 = 183, World24 = 184, World25 = 185, World26 = 186, World27 = 187, World28 = 188, World29 = 189, World30 = 190, World31 = 191, World32 = 192, World33 = 193, World34 = 194, World35 = 195, World36 = 196, World37 = 197, World38 = 198, World39 = 199, World40 = 200, World41 = 201, World42 = 202, World43 = 203, World44 = 204, World45 = 205, World46 = 206, World47 = 207, World48 = 208, World49 = 209, World50 = 210, World51 = 211, World52 = 212, World53 = 213, World54 = 214, World55 = 215, World56 = 216, World57 = 217, World58 = 218, World59 = 219, World60 = 220, World61 = 221, World62 = 222, World63 = 223, World64 = 224, World65 = 225, World66 = 226, World67 = 227, World68 = 228, World69 = 229, World70 = 230, World71 = 231, World72 = 232, World73 = 233, World74 = 234, World75 = 235, World76 = 236, World77 = 237, World78 = 238, World79 = 239, World80 = 240, World81 = 241, World82 = 242, World83 = 243, World84 = 244, World85 = 245, World86 = 246, World87 = 247, World88 = 248, World89 = 249, World90 = 250, World91 = 251, World92 = 252, World93 = 253, World94 = 254, World95 = 255, KeypadZero = 256, KeypadOne = 257, KeypadTwo = 258, KeypadThree = 259, KeypadFour = 260, KeypadFive = 261, KeypadSix = 262, KeypadSeven = 263, KeypadEight = 264, KeypadNine = 265, KeypadPeriod = 266, KeypadDivide = 267, KeypadMultiply = 268, KeypadMinus = 269, KeypadPlus = 270, KeypadEnter = 271, KeypadEquals = 272, Up = 273, Down = 274, Right = 275, Left = 276, Insert = 277, Home = 278, End = 279, PageUp = 280, PageDown = 281, F1 = 282, F2 = 283, F3 = 284, F4 = 285, F5 = 286, F6 = 287, F7 = 288, F8 = 289, F9 = 290, F10 = 291, F11 = 292, F12 = 293, F13 = 294, F14 = 295, F15 = 296, NumLock = 300, CapsLock = 301, ScrollLock = 302, RightShift = 303, LeftShift = 304, RightControl = 305, LeftControl = 306, RightAlt = 307, LeftAlt = 308, RightMeta = 309, LeftMeta = 310, LeftSuper = 311, RightSuper = 312, Mode = 313, Compose = 314, Help = 315, Print = 316, SysReq = 317, Break = 318, Menu = 319, Power = 320, Euro = 321, Undo = 322, ButtonX = 1000, ButtonY = 1001, ButtonA = 1002, ButtonB = 1003, ButtonR1 = 1004, ButtonL1 = 1005, ButtonR2 = 1006, ButtonL2 = 1007, ButtonR3 = 1008, ButtonL3 = 1009, ButtonStart = 1010, ButtonSelect = 1011, DPadLeft = 1012, DPadRight = 1013, DPadUp = 1014, DPadDown = 1015, Thumbstick1 = 1016, Thumbstick2 = 1017, Thumbstick1Up = 1018, Thumbstick1Down = 1019, Thumbstick1Left = 1020, Thumbstick1Right = 1021, Thumbstick2Up = 1022, Thumbstick2Down = 1023, Thumbstick2Left = 1024, Thumbstick2Right = 1025, MouseLeftButton = 1026, MouseRightButton = 1027, MouseMiddleButton = 1028, MouseBackButton = 1029, MouseNoButton = 1030, MouseX = 1031, MouseY = 1032, MousePosition = 1033, TouchPosition = 1034, MouseWheel = 1035, TrackpadPan = 1040, TrackpadPinch = 1045, MouseDelta = 1048, TouchDelta = 1049, TouchPinch = 1050, ButtonCenter = 1051, ButtonBack = 1052, ButtonUp = 1053, ButtonDown = 1054, ButtonLeft = 1055, ButtonRight = 1056, RotationRate = 1061, PitchRate = 1062, YawRate = 1063, RollRate = 1064, LinearAcceleration = 1070, Gravity = 1075, PitchTilt = 1080, RollTilt = 1081, SpatialOrientation = 1082 }
enums.KeyCodeStringFormat = { Default = 0, Abbreviated = 1 }
enums.LightAttenuationMode = { Legacy = 0, Realistic = 1 }
enums.LightingStyle = { Realistic = 0, Soft = 1 }
enums.LineJoinMode = { Round = 0, Bevel = 1, Miter = 2 }
enums.ListenerLocation = { Default = 0, None = 1, Character = 2, Camera = 3 }
enums.ListenerType = { Camera = 0, CFrame = 1, ObjectPosition = 2, ObjectCFrame = 3 }
enums.LoadCharacterLayeredClothing = { Default = 0, Disabled = 1, Enabled = 2 }
enums.LoadDynamicHeads = { Default = 0, Disabled = 1, Enabled = 2 }
enums.LuauTypeCheckMode = { Default = 0, NoCheck = 1, Nonstrict = 2, Strict = 3 }
enums.MarketplaceBulkPurchasePromptStatus = { Completed = 1, Aborted = 2, Error = 3 }
enums.MatchmakingType = { Default = 1, XboxOnly = 2, PlayStationOnly = 3 }
enums.Material = { Plastic = 256, SmoothPlastic = 272, Neon = 288, Wood = 512, WoodPlanks = 528, Marble = 784, Basalt = 788, Slate = 800, CrackedLava = 804, Concrete = 816, Limestone = 820, Granite = 832, Pavement = 836, Brick = 848, Pebble = 864, Cobblestone = 880, Rock = 896, Sandstone = 912, CorrodedMetal = 1040, DiamondPlate = 1056, Foil = 1072, Metal = 1088, Grass = 1280, LeafyGrass = 1284, Sand = 1296, Fabric = 1312, Snow = 1328, Mud = 1344, Ground = 1360, Asphalt = 1376, Salt = 1392, Ice = 1536, Glacier = 1552, Glass = 1568, ForceField = 1584, Air = 1792, Water = 2048, Cardboard = 2304, Carpet = 2305, CeramicTiles = 2306, ClayRoofTiles = 2307, RoofShingles = 2308, Leather = 2309, Plaster = 2310, Rubber = 2311 }
enums.MaterialPattern = { Regular = 0, Organic = 1 }
enums.MembershipType = { None = 0, BuildersClub = 1, TurboBuildersClub = 2, OutrageousBuildersClub = 3, Premium = 4 }
enums.MeshPartHeadsAndAccessories = { Default = 0, Disabled = 1, Enabled = 2 }
enums.MeshType = { Head = 0, Torso = 1, Wedge = 2, Sphere = 3, Cylinder = 4, FileMesh = 5, Brick = 6, Prism = 7, Pyramid = 8, ParallelRamp = 9, RightAngleRamp = 10, CornerWedge = 11 }
enums.MessageType = { MessageOutput = 0, MessageInfo = 1, MessageWarning = 2, MessageError = 3 }
enums.ModelLevelOfDetail = { Automatic = 0, StreamingMesh = 1, Disabled = 2, SLIM = 4 }
enums.ModelStreamingBehavior = { Default = 0, Legacy = 1, Improved = 2 }
enums.ModelStreamingMode = { Default = 0, Atomic = 1, Persistent = 2, PersistentPerPlayer = 3, Nonatomic = 4 }
enums.ModifierKey = { Shift = 0, Ctrl = 1, Alt = 2, Meta = 3 }
enums.MouseBehavior = { Default = 0, LockCenter = 1, LockCurrentPosition = 2 }
enums.NameOcclusion = { NoOcclusion = 0, EnemyOcclusion = 1, OccludeAll = 2 }
enums.NormalId = { Right = 0, Top = 1, Back = 2, Left = 3, Bottom = 4, Front = 5 }
enums.OrientationAlignmentMode = { OneAttachment = 0, TwoAttachment = 1 }
enums.OrthographicMode = { Vertical = 0, Horizontal = 1, Diagonal = 2, MaxAxis = 3 }
enums.OverrideMouseIconBehavior = { None = 0, ForceShow = 1, ForceHide = 2 }
enums.PartType = { Ball = 0, Block = 1, Cylinder = 2, Wedge = 3, CornerWedge = 4, Capsule = 5 }
enums.ParticleEmitterShape = { Box = 0, Sphere = 1, Cylinder = 2, Disc = 3 }
enums.ParticleEmitterShapeInOut = { Outward = 0, Inward = 1, InAndOut = 2 }
enums.ParticleEmitterShapeStyle = { Volume = 0, Surface = 1 }
enums.ParticleFlipbookLayout = { None = 0, Grid2x2 = 1, Grid4x4 = 2, Grid8x8 = 3, Custom = 4 }
enums.ParticleFlipbookMode = { Loop = 0, OneShot = 1, PingPong = 2, Random = 3 }
enums.ParticleOrientation = { FacingCamera = 0, FacingCameraWorldUp = 1, VelocityParallel = 2, VelocityPerpendicular = 3 }
enums.PathfindingUseImprovedSearch = { Default = 0, Disabled = 1, Enabled = 2 }
enums.PhysicsSteppingMethod = { Default = 0, Fixed = 1, Adaptive = 2 }
enums.PioneerSource = { Roblox = 0, DaveyBazooka = 1, Oof = 2, RobloxPioneerTest = 3 }
enums.PlaybackState = { Begin = 0, Delayed = 1, Playing = 2, Paused = 3, Completed = 4, Cancelled = 5 }
enums.PlayerCharacterDestroyBehavior = { Default = 0, Disabled = 1, Enabled = 2 }
enums.PlayerDeviceTrustLevel = { Pending = 0, Unknown = 1, None = 2, Standard = 3, Full = 4 }
enums.PlayerPresence = { Loading = 0, Connected = 1 }
enums.PoseEasingDirection = { In = 0, Out = 1, InOut = 2 }
enums.PoseEasingStyle = { Linear = 0, Constant = 1, Elastic = 2, Cubic = 3, Bounce = 4, CubicV2 = 5 }
enums.PositionAlignmentMode = { OneAttachment = 0, TwoAttachment = 1 }
enums.PredictionMode = { Automatic = 0, On = 1, Off = 2 }
enums.PredictiveStreamingMode = { Default = 0, Enabled = 1, Disabled = 2 }
enums.PreferredInput = { KeyboardAndMouse = 0, Gamepad = 1, Touch = 2, MicroGamepad = 3 }
enums.PreferredTextSize = { Medium = 1, Large = 2, Larger = 3, Largest = 4 }
enums.ProductPurchaseDecision = { NotProcessedYet = 0, PurchaseGranted = 1 }
enums.ProjectionType = { Perspective = 0, Orthographic = 1 }
enums.PromptExperienceDetailsResult = { PromptClosed = 0, TeleportAttempted = 1 }
enums.ProximityPromptExclusivity = { OnePerButton = 0, OneGlobally = 1, AlwaysShow = 2 }
enums.ProximityPromptStyle = { Default = 0, Custom = 1 }
enums.R15CollisionType = { OuterBox = 0, InnerBox = 1 }
enums.RaycastFilterType = { Exclude = 0, Include = 1 }
enums.ReceiptType = { DeveloperProduct = 0, RobuxTransferSender = 1, RobuxTransferReceiver = 2 }
enums.RejectCharacterDeletions = { Default = 0, Disabled = 1, Enabled = 2 }
enums.RenderFidelity = { Automatic = 0, Precise = 1, Performance = 2 }
enums.RenderPriority = { First = 0, Input = 100, Camera = 200, Character = 300, Last = 2000 }
enums.RenderingCacheOptimizationMode = { Default = 0, Disabled = 1, Enabled = 2 }
enums.ReplicationMode = { Automatic = 0, Low = 1, Medium = 2, High = 3 }
enums.ResamplerMode = { Default = 0, Pixelated = 1 }
enums.ReservedHighlightId = { Standard = 0, Active = 131072, Hover = 262144, Selection = 524288, NegatedPart = 1048576 }
enums.ReturnKeyType = { Default = 0, Done = 1, Go = 2, Next = 3, Search = 4, Send = 5 }
enums.ReverbType = { NoReverb = 0, GenericReverb = 1, PaddedCell = 2, Room = 3, Bathroom = 4, LivingRoom = 5, StoneRoom = 6, Auditorium = 7, ConcertHall = 8, Cave = 9, Arena = 10, Hangar = 11, CarpettedHallway = 12, Hallway = 13, StoneCorridor = 14, Alley = 15, Forest = 16, City = 17, Mountains = 18, Quarry = 19, Plain = 20, ParkingLot = 21, SewerPipe = 22, UnderWater = 23 }
enums.RollOffMode = { Inverse = 0, Linear = 1, LinearSquare = 2, InverseTapered = 3 }
enums.RolloutState = { Default = 0, Disabled = 1, Enabled = 2 }
enums.RotationOrder = { XYZ = 0, XZY = 1, YZX = 2, YXZ = 3, ZXY = 4, ZYX = 5 }
enums.RsvpStatus = { None = 0, Going = 1, NotGoing = 2 }
enums.RtlTextSupport = { Default = 0, Disabled = 1, Enabled = 2 }
enums.RunContext = { Legacy = 0, Server = 1, Client = 2, Plugin = 3 }
enums.RunState = { Stopped = 0, Running = 1, Paused = 2 }
enums.SafeAreaCompatibility = { None = 0, FullscreenExtension = 1 }
enums.SandboxedInstanceMode = { Default = 0, Experimental = 1 }
enums.SaveFilter = { SaveWorld = 0, SaveGame = 1, SaveAll = 2 }
enums.ScaleType = { Stretch = 0, Slice = 1, Tile = 2, Fit = 3, Crop = 4 }
enums.ScreenInsets = { None = 0, DeviceSafeInsets = 1, CoreUISafeInsets = 2, TopbarSafeInsets = 3 }
enums.ScreenOrientation = { LandscapeLeft = 0, LandscapeRight = 1, LandscapeSensor = 2, Portrait = 3, Sensor = 4 }
enums.ScrollBarInset = { None = 0, ScrollBar = 1, Always = 2 }
enums.ScrollingDirection = { X = 1, Y = 2, XY = 4 }
enums.SelectionBehavior = { Escape = 0, Stop = 1 }
enums.SelfViewPosition = { LastPosition = 0, TopLeft = 1, TopRight = 2, BottomLeft = 3, BottomRight = 4 }
enums.SignalBehavior = { Default = 0, Immediate = 1, Deferred = 2, AncestryDeferred = 3 }
enums.SizeConstraint = { RelativeXY = 0, RelativeXX = 1, RelativeYY = 2 }
enums.SortDirection = { Ascending = 0, Descending = 1 }
enums.SortOrder = { Name = 0, Custom = 1, LayoutOrder = 2 }
enums.SpecialKey = { Insert = 0, Home = 1, End = 2, PageUp = 3, PageDown = 4, ChatHotkey = 5 }
enums.StartCorner = { TopLeft = 0, TopRight = 1, BottomLeft = 2, BottomRight = 3 }
enums.Status = { Poison = 0, Confusion = 1 }
enums.StepFrequency = { Hz60 = 0, Hz30 = 1, Hz15 = 2, Hz10 = 3, Hz5 = 4, Hz1 = 5 }
enums.StreamOutBehavior = { Default = 0, LowMemory = 1, Opportunistic = 2 }
enums.StreamingIntegrityMode = { Default = 0, Disabled = 1, MinimumRadiusPause = 2, PauseOutsideLoadedArea = 3 }
enums.StrokeSizingMode = { FixedSize = 0, ScaledSize = 1 }
enums.Style = { AlternatingSupports = 0, BridgeStyleSupports = 1, NoSupports = 2 }
enums.SurfaceGuiShape = { Flat = 0, CurvedHorizontally = 1 }
enums.SurfaceGuiSizingMode = { FixedSize = 0, PixelsPerStud = 1 }
enums.SurfaceType = { Smooth = 0, Glue = 1, Weld = 2, Studs = 3, Inlet = 4, Universal = 5, Hinge = 6, Motor = 7, SteppingMotor = 8, SmoothNoOutlines = 10 }
enums.TableMajorAxis = { RowMajor = 0, ColumnMajor = 1 }
enums.Technology = { Legacy = 0, Voxel = 1, Compatibility = 2, ShadowMap = 3, Future = 4, Unified = 5 }
enums.TerrainAcquisitionMethod = { None = 0, Legacy = 1, Template = 2, Generate = 3, Import = 4, Convert = 5, EditAddTool = 6, EditSeaLevelTool = 7, EditReplaceTool = 8, RegionFillTool = 9, RegionPasteTool = 10, Other = 11 }
enums.TextDirection = { Auto = 0, LeftToRight = 1, RightToLeft = 2 }
enums.TextFilterContext = { PublicChat = 1, PrivateChat = 2 }
enums.TextInputType = { Default = 0, NoSuggestions = 1, Number = 2, Email = 3, Phone = 4, Password = 5, PasswordShown = 6, Username = 7, OneTimePassword = 8, NewPassword = 9, NewPasswordShown = 10, AlphanumericCode = 11 }
enums.TextTruncate = { None = 0, AtEnd = 1, SplitWord = 2 }
enums.TextXAlignment = { Left = 0, Right = 1, Center = 2 }
enums.TextYAlignment = { Top = 0, Center = 1, Bottom = 2 }
enums.TextureMode = { Stretch = 0, Wrap = 1, Static = 2 }
enums.TextureQueryType = { NonHumanoid = 0, NonHumanoidOrphaned = 1, Humanoid = 2, HumanoidOrphaned = 3 }
enums.ThumbnailSize = { Size48x48 = 0, Size180x180 = 1, Size420x420 = 2, Size60x60 = 3, Size100x100 = 4, Size150x150 = 5, Size352x352 = 6 }
enums.ThumbnailType = { HeadShot = 0, AvatarBust = 1, AvatarThumbnail = 2 }
enums.TouchCameraMovementMode = { Default = 0, Classic = 1, Follow = 2, Orbital = 3 }
enums.TouchMovementMode = { Default = 0, Thumbstick = 1, DPad = 2, Thumbpad = 3, ClickToMove = 4, DynamicThumbstick = 5 }
enums.TriStateBoolean = { Unknown = 0, True = 1, False = 2 }
enums.UIFlexAlignment = { None = 0, Fill = 1, SpaceAround = 2, SpaceBetween = 3, SpaceEvenly = 4 }
enums.UIFlexMode = { None = 0, Grow = 1, Shrink = 2, Fill = 3, Custom = 4 }
enums.UIInteractionMode = { AllowUserChoice = 0, FocusSelection = 1, VirtualCursor = 2 }
enums.UiMessageType = { UiMessageError = 0, UiMessageInfo = 1 }
enums.UsageContext = { Default = 0, Preview = 1 }
enums.UserCFrame = { Head = 0, LeftHand = 1, RightHand = 2, Floor = 3 }
enums.UserInputState = { Begin = 0, Change = 1, End = 2, Cancel = 3, None = 4 }
enums.UserInputType = { MouseButton1 = 0, MouseButton2 = 1, MouseButton3 = 2, MouseWheel = 3, MouseMovement = 4, Touch = 7, Keyboard = 8, Focus = 9, Accelerometer = 10, Gyro = 11, Gamepad1 = 12, Gamepad2 = 13, Gamepad3 = 14, Gamepad4 = 15, Gamepad5 = 16, Gamepad6 = 17, Gamepad7 = 18, Gamepad8 = 19, TextInput = 20, InputMethod = 21, None = 22 }
enums.VRControllerModelMode = { Disabled = 0, Transparent = 1 }
enums.VRLaserPointerMode = { Disabled = 0, Pointer = 1, DualPointer = 2 }
enums.VRPresentationMode = { Stereo = 0, Flat = 1 }
enums.VRScaling = { World = 0, Off = 1 }
enums.VRSessionState = { Undefined = 0, Idle = 1, Visible = 2, Focused = 3, Stopping = 4 }
enums.VRTouchpad = { Left = 0, Right = 1 }
enums.VRTouchpadMode = { Touch = 0, VirtualThumbstick = 1, ABXY = 2 }
enums.VelocityConstraintMode = { Line = 0, Plane = 1, Vector = 2 }
enums.VerifiedLevel = { Low = 0, High = 1 }
enums.VerticalAlignment = { Center = 0, Top = 1, Bottom = 2 }
enums.VerticalScrollBarPosition = { Right = 0, Left = 1 }
enums.VibrationMotor = { Large = 0, Small = 1, LeftTrigger = 2, RightTrigger = 3, LeftHand = 4, RightHand = 5 }
enums.VideoSampleSize = { Small = 0, Medium = 1, Large = 2, Full = 3 }
enums.VirtualCursorMode = { Default = 0, Disabled = 1, Enabled = 2 }
enums.VolumetricAudio = { Disabled = 0, Automatic = 1, Enabled = 2 }
enums.WaterDirection = { NegX = 0, X = 1, NegY = 2, Y = 3, NegZ = 4, Z = 5 }
enums.WaterForce = { None = 0, Small = 1, Medium = 2, Strong = 3, Max = 4 }
enums.WebStreamClientType = { SSE = 0, RawStream = 1, WebSocket = 2 }
enums.WrapLayerAutoSkin = { Disabled = 0, EnabledPreserve = 1, EnabledOverride = 2 }
enums.WrapLayerDebugMode = { None = 0, BoundCage = 1, LayerCage = 2, BoundCageAndLinks = 3, Reference = 4, Rbf = 5, OuterCage = 6, ReferenceMeshAfterMorph = 7, HSROuterDetail = 8, HSROuter = 9, HSRInner = 10, HSRInnerReverse = 11, LayerCageFittedToBase = 12, LayerCageFittedToPrev = 13, PreWrapDeformerOuterCage = 14, SkinningTransfer = 15 }
enums.WrapTargetDebugMode = { None = 0, TargetCageOriginal = 1, TargetCageCompressed = 2, TargetCageInterface = 3, TargetLayerCageOriginal = 4, TargetLayerCageCompressed = 5, TargetLayerInterface = 6, Rbf = 7, OuterCageDetail = 8, PreWrapDeformerCage = 9 }
enums.ZIndexBehavior = { Global = 0, Sibling = 1 }
local legacy: { [string]: { [string]: string } } = {}
legacy.AccessoryType = { TeeShirt = "TShirt" }
legacy.AssetType = { TeeShirt = "TShirt", TeeShirtAccessory = "TShirtAccessory" }
legacy.BinType = { Laser = "Script", Rocket = "Script", Slingshot = "Script" }
legacy.ContextActionPriority = { Default = "Medium" }
legacy.DeveloperMemoryTag = { PhysicsParts = "BaseParts" }
legacy.ExplosionType = { CratersAndDebris = "Craters" }
legacy.FluidForces = { Enabled = "Experimental" }
legacy.Font = { Montserrat = "Gotham", GothamSemibold = "GothamMedium", MontserratMedium = "GothamMedium", MontserratBold = "GothamBold", MontserratBlack = "GothamBlack" }
legacy.FormFactor = { Block = "Brick" }
legacy.InputType = { Action1 = "NoInput", Action2 = "NoInput", Action3 = "NoInput", Action4 = "NoInput", Action5 = "NoInput", LeftTread = "NoInput", RightTread = "NoInput", Steer = "NoInput", Throtle = "NoInput", Throttle = "NoInput", UpDown = "NoInput" }
legacy.KeyCode = { Unknown = "None", Touch = "TouchPosition" }
legacy.Material = { ["Corroded Metal"] = "CorrodedMetal", Aluminum = "Foil" }
legacy.ModelLevelOfDetail = { Deactivated = "Disabled" }
legacy.RaycastFilterType = { Blacklist = "Exclude", Whitelist = "Include" }
legacy.Style = { ["Alternating Supports"] = "AlternatingSupports", ["Bridge Style Supports"] = "BridgeStyleSupports", ["No Supports"] = "NoSupports" }
legacy.SurfaceType = { Spawn = "Smooth", Unjoinable = "Smooth", Bumps = "Glue" }
local others = " AccountService AchievementService ActivityHistoryEventService AdGui AdPlacement AdPortal AdService AdvancedDragger AirController AnimatedImageService AnimationBinding AnimationFromVideoCreatorService AnimationFromVideoCreatorStudioService AnimationGraphDefinition AnimationImportData AnimationNode AnimationNodeDefinition AnimationPlayer AnimationRigData AnimationStreamTrack AnimationValueNodeDefinition AnimationValueOutputDefinition Annotation AnnotationsService AppAgeSignalsService AppHandle AppLifecycleObserverService AppRatingPromptService AppStorageService AppUpdateService AssetCounterService AssetDeliveryProxy AssetImportService AssetImportSession AssetManagerService AssetPatchSettings AssetQualityService AssetSoundEffect AtmosphereSensor AudioAnalyzer AudioChannelMixer AudioChannelSplitter AudioChorus AudioCompressor AudioDeviceInput AudioDeviceOutput AudioDistortion AudioEcho AudioEmitter AudioEqualizer AudioFader AudioFilter AudioFlanger AudioFocusService AudioGate AudioLimiter AudioListener AudioPages AudioPitchShifter AudioPlayer AudioRecorder AudioReverb AudioSearchParams AudioSpeechToText AudioStreamReader AudioStreamWriter AudioTextToSpeech AudioTremolo AudioWindSynthesizer AuroraScriptObject AuthService AvatarAbilityRules AvatarAccessoryRules AvatarAnimationRules AvatarChatService AvatarCollisionRules AvatarCreationService AvatarEditorService AvatarEffectDescription AvatarImportService AvatarSettings BackendReplicatedStorage BackendServerScriptService BackendServerStorage Backpack BanHistoryPages BaseCoreGuiConfiguration BaseImportData BinaryStringValue BodyAngularVelocity BodyForce BodyPartDescription BodyThrust BranchService Breakpoint BrowserService BubbleChatConfiguration BubbleChatMessageProperties BugReporterService BuoyancySensor CSGDictionaryService CacheableContentProvider CallingService CalloutService Capture CaptureService CapturesPages CapturesViewConfiguration CatalogPages ChangeHistoryService ChangeHistoryStreamingService ChannelSelectorSoundEffect ChannelTabsConfiguration ChatInputBarConfiguration ChatWindowConfiguration ChatWindowMessageProperties ChorusSoundEffect ClientReplicator ClientStorageService ClimbController CloudCRUDService CloudClientService CloudExecutionService CloudLocalizationTable ClusterPacketCache Collaborator CollaboratorsService ColorGradingEffect CommerceService CompositeValueCurve ComputeFunctionEditingService ComputeFunctionService ConfigService ConfigSnapshot ConfigureServerService ConnectivityService ControlState Controller ControllerBase ControllerManager ControllerPartSensor ControllerSensor ControllerService CookiesService CoreGui CoreGuiConfiguration CorePackages CoreScript CoreScriptDebuggingManagerHelper CoreScriptSyncService CreationDBService CreatorStoreService CrossDMCommandService CrossDMScriptChangeListener CurveAnimation CustomEvent CustomEventReceiver CustomFaceControls CustomLog CustomSoundEffect CylindricalConstraint DataModelChangeLogService DataModelDiff DataModelSession DataStoreGetOptions DataStoreInfo DataStoreKey DataStoreKeyPages DataStoreListingPages DataStoreObjectVersionInfo DataStorePages DataStoreVersionPages DebugSettings DebuggablePluginWatcher DebuggerBreakpoint DebuggerConnection DebuggerConnectionManager DebuggerLuaResponse DebuggerManager DebuggerUIService DebuggerVariable DebuggerWatch DeferredAssetManagerService DesignFoundationsService DeviceDisplayService DeviceIdService DialogChoice DigitsRigDescription DisplayWakeLock DistortionSoundEffect DockWidgetPluginGui DoubleConstrainedValue DraftsService DragDetector Dragger DraggerService DynamicRotate EchoSoundEffect EditableImage EditableMesh EditableService EditorSourceService EncodingService EulerRotationCurve EventIngestService ExampleV2Service ExecutedRemoteCommand ExperienceAuthService ExperienceInviteOptions ExperienceNotificationService ExperienceService ExperienceStateCaptureService ExperienceStateRecordingService ExplorerFilter ExplorerFilterAutocompleter ExplorerServiceVisibilityService ExternalIdentityService FaceAnimatorService FaceControls FacialAgeEstimationService FacialAnimationRecordingService FacialAnimationStreamingServiceStats FacialAnimationStreamingServiceV2 FacialAnimationStreamingSubsessionStats FacsImportData Feature FeatureMatchingService FeatureMatchingSession FeatureMatchingTable FeatureRestrictionManager FeatureSearchParams File FileManagerService FilePickerService FileSyncReplicationService Flag FlagStand FlagStandService FlangeSoundEffect FloatCurve FluidForceSensor FlyweightService FollowRotationBoneBehavior FollowTwistBoneBehavior FriendPages FriendService FriendsCallingInstance FriendsCallingParticipant FriendsCallingService FunctionalTest GameDownloaderService GamePassService GameSettings GamepadService GeneratedFolder GenerationService GenericChallengeService GenericSettings Geometry GeometryService GetTextBoundsParams GlobalSettings GongService GroundController GroupImportData GroupService GuiMain GuidRegistryService HSRDataContentProvider Handles HapticEffect HarmonyService Hat HeapProfilerService HeatmapQueryService HeatmapService HeightmapImporterService HiddenPlayerService HiddenSurfaceRemovalAsset Hint Hole Hopper HttpRbxApiService HttpRequest HumanoidController HumanoidRigDescription IKControl ILegacyStudioBridge IXPService ImageHandleAdornment ImageScreenCaptureService ImportSession IncrementalPatchBuilder InputActionLabel InputDebugService InputReplayService InstanceExtensionsService InstanceFileSyncService InstanceRegistryService IntConstrainedValue IntegrityService IntentService InternalMessagingService InternalMessagingServiceVerifier IntersectOperation InventoryPages JointImportData JointsService KeyboardService KeyframeMarker LanguageService LegacyStudioBridge LinkedInstanceService LinkingService LiveScriptingService LiveSyncService LoadedFile LoadedFileService LocalDebuggerConnection LocalStorageService LodDataEntity LodDataService LogReporterService Logger LoginService LuaSettings LuaWebService LuauExpression LuauExpressionService LuauScriptAnalyzerService MLModelDeliveryService MLService MLSession MakeupDescription ManualGlue MarkerCurve MatchmakingService MaterialGenerationService MaterialImportData MemStorageConnection MemStorageService MemoryStoreDistributedCounter MemoryStoreHashMap MemoryStoreHashMapPages MemoryStoreQueue MemoryStoreSortedMap MeshContentProvider MeshImportData Message MessageBusConnection MessageBusService MetaBreakpoint MetaBreakpointContext MetaBreakpointManager MicroProfilerService ModelInfoService ModerationService MomentsService MotorFeature MouseService MultipleDocumentInterfaceInstance NavigationGenerator NavigationLink NavigationMeshConfiguration NavigationModifier NavigationPathFollower NavigationService NegateOperation NetworkClient NetworkMarker NetworkPeer NetworkReplicator NetworkServer NetworkSettings Noise NonReplicatedCSGDictionaryService NotificationService OmniRecommendationsService OpenCloudApiV1 OpenCloudService OperationGraph OutfitPages OutputLink PackageLink PackageService PackageUIService Packages Pages ParabolaAdornment PartOperationAsset ParticipantHandle ParticleEmitter2D PartyEmulatorService PatchBundlerFileWatch PatchMapping Path Path3D PathfindingLink PausedState PausedStateBreakpoint PausedStateException PerformanceControlService PermissionsService PhysicsActivitySensor PhysicsSettings PickedFile PinShortcutService PlaceAssetIdsService PlaceSettings PlaceStatsService PlacesService Plane PlaneConstraint Platform PlatformCloudStorageService PlatformFriendsService PlatformLibraries PlayerData PlayerDataService PlayerEmulatorService PlayerHydrationService PlayerListConfiguration PlayerMouse PlayerRole PlayerViewService Plugin PluginAction PluginCapabilities PluginConnection PluginConnectionService PluginDebugService PluginDragEvent PluginGui PluginGuiService PluginManagementService PluginManager PluginManagerInterface PluginMenu PluginMouse PluginPolicyService PluginService PluginToolbar PluginToolbarButton PointsService PopLatencyService Preloaded ProceduralBehaviorSchedulerService ProceduralModel ProcessInstancePhysicsService ProjectService PublishService PyramidHandleAdornment QWidgetPluginGui QueueMessage QueueService RTAnimationTracker RbxAnalyticsService RealtimeMedia RecommendationPages RecommendationService ReflectionMetadata ReflectionMetadataCallbacks ReflectionMetadataClass ReflectionMetadataClasses ReflectionMetadataEnum ReflectionMetadataEnumItem ReflectionMetadataEnums ReflectionMetadataEvents ReflectionMetadataFunctions ReflectionMetadataItem ReflectionMetadataMember ReflectionMetadataProperties ReflectionMetadataYieldFunctions ReflectionService RelativeGui RemoteCommandService RemoteCursorService RemoteDebuggerServer RenderSettings RenderingTest RequestOrchestratorService RibbonNotificationService RobloxPluginGuiService RobloxReplicatedStorage RobloxSerializableInstance RobloxServerStorage RolloutValidation RolloutValidationService RomarkRbxAnalyticsService RomarkService RootImportData Rotate RotateP RotateV RotationCurve RtMessagingService RunningAverageItemDouble RunningAverageItemInt RunningAverageTimeIntervalItem RuntimeContentService RuntimeScriptService SafetyService SceneAnalysisService SceneSnapshot ScreenshotCapture ScreenshotHud ScriptBuilder ScriptChangeService ScriptCloneWatcher ScriptCloneWatcherHelper ScriptCommitService ScriptContext ScriptDebugger ScriptDebuggerService ScriptDiagnosticsService ScriptDocument ScriptEditorService ScriptProfilerService ScriptRegistrationService ScriptRuntime ScriptScannerService ScriptService Selection SelectionHighlightManager SelectionLasso SelectionPartLasso SelectionPointLasso SelfViewConfiguration SensorBase SerializationService ServerReplicator ServiceVisibilityService SessionCheckService SessionService SessionStorage SharedTableRegistry SkateboardController SkateboardPlatform Skin SlimAnimationDataEntity SlimAnimationReplicationService SlimContentProvider SlimDebugSettings SlimReplicationService SlimService SmoothVoxelsUpgraderService SolidModelContentProvider SoundShimService SpawnerService StackFrame StandalonePluginScripts StandardPages StandardQueue StartPageService StartupMessageService StateMachineDefinition StateMachineTransitionDefinition StatsItem Status StopWatchReporter Studio StudioActionOverride StudioAssetService StudioAttachment StudioCallout StudioCameraService StudioCaptureService StudioData StudioDeviceEmulatorService StudioDeviceSimulatorService StudioObjectBase StudioPublishService StudioScreenshotCapture StudioScriptDebugEventListener StudioSdkService StudioService StudioTestService StudioTheme StudioUserService StudioWidget StudioWidgetsService StyleBase StyleDerive StyleLink StyleQuery StyleRule StyleSheet StylingService SurfaceSelection SwimController SyncScriptBuilder SystemThemeService TaskScheduler TeamCreateData TeamCreatePublishService TeamCreateService TelemetryService TeleportAsyncResult TemporaryCageMeshProvider TemporaryScriptService TerrainDetail TerrainIterateOperation TerrainModifyOperation TerrainReadOperation TerrainRegion TerrainWriteOperation TestCase TestCoordinatorService TestDiscovery TestExecutionContext TestFailure TestResult TestRunRequest TestRunResult TestSuite TextBoxService TextChannelWindow TextChatCommand TextChatConfigurations TextChatMessage TextChatMessageProperties TextDocument TextFilterTranslatedResult TextSource TextureGenerationPartGroup TextureGenerationService TextureGenerationUnwrappingRequest ThirdPartyUserService ThreadState TimerService ToastNotificationService TorsionSpringConstraint TotalCountTimeIntervalItem TouchInputService TouchTransmitter TraceRouteService TracerService TrackerLodController TrackerStreamAnimation Translator TremoloSoundEffect TutorialService UGCAvatarService UGCValidationService UIBlur UIDragDetector UIDragDetectorService UIShadow UniqueIdLookupService UniversalConstraint UnvalidatedAssetService UserGameSettings UserSettings UserStorageService VRStatusService ValueCurve Vector3Curve VehicleController VelocityMotor VersionControlService VideoCapture VideoCaptureService VideoDeviceInput VideoDisplay VideoPlayer VideoSampler VideoScreenCaptureService VideoService ViewportCamera VirtualFileSystem VirtualInput VirtualInputManager VirtualUser VisibilityCheckDispatcher Visit VisualizationMode VisualizationModeCategory VisualizationModeService VoiceChatInternal VoiceChatService VoxelBuffer WebSocketClient WebSocketService WebStreamClient WebViewService WindowProtocolService Wire WorkspaceAnnotation WrapContentProvider WrapDeformer WrapTextureTransfer "
return { classes = classes, enums = enums, legacy = legacy, others = others }

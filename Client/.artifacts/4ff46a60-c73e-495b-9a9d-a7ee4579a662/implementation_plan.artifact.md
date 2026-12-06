# Fix Build Error: Missing Member `textSecondary` in `AppColors`

The build failed because `AppColors.textSecondary` is referenced in `task_details_screen.dart` but is not defined in `app_colors.dart`.

## User Review Required

> [!IMPORTANT]
> I am adding `textPrimary` and `textSecondary` constants to `AppColors` to represent standard text colors for light mode. These will be mapped to `grey900` and `grey600` respectively, which aligns with common design patterns observed in the project.

## Proposed Changes

### Core Theme

#### [MODIFY] [app_colors.dart](file:///C:/Users/ayush/OneDrive/Desktop/created-projects/Htrack/Client/lib/core/theme/app_colors.dart)
Add `textPrimary` and `textSecondary` constants to the `AppColors` class.

## Verification Plan

### Automated Tests
- Run `flutter run` to ensure the app compiles and launches successfully.
- Verify that `lib/features/dashboard/presentation/screens/task_details_screen.dart` no longer has the kernel snapshot error.

### Manual Verification
- Check the 'Cancel' button color in the "Clock-In Required" dialog in `TaskDetailsScreen` to ensure it looks correct in light mode.

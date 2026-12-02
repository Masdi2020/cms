# Application structure

The app uses a Flutter adaptation of Model–Controller–Request–Service and atomic
UI composition. Dependencies are passed through constructors; no additional
state-management package or dependency-injection framework is required.

```text
lib/
  main.dart                 Environment loading and Supabase initialization
  app.dart                  MaterialApp composition
  models/                   Database row shape, typed page results, form metadata
  controllers/              Home, event, division, and task operations
  requests/                 Form normalization and input/file validation
  services/                 Supabase Auth, database, storage, realtime
  utils/                    Date/progress formatting and error messages
  ui/
    atoms/                  Avatar and role badge
    molecules/              Detail rows, metrics, loading/error/empty states
    organisms/              User/event/profile cards, editor and confirmation dialogs
    templates/              Responsive page layout
    pages/                  Navigation, dialogs, widget state, and composition
    theme/                  Application colors and component styling
```

Spacing uses `AppSpacing.of(context)` from `ui/theme/app_spacing.dart` instead
of numeric gaps and padding scattered through widgets. Small gaps stay stable;
larger gaps and page/card padding adapt to compact phones, phones, and wider
screens. Tune spacing centrally. Icon and control dimensions remain independent.
`ResponsiveGrid` uses its available layout width and text scale to arrange
statistics into as many columns as fit, with equal card heights within each row. Tests cover 320, 768, and 1440 logical pixels
and text scaling up to 2×.

Use `Row.spacing` or `Column.spacing` for uniform gaps, with values from
`AppSpacing`. Keep `Padding` for edges, and `SizedBox` for deliberately unequal
gaps or explicit widget sizes such as progress indicators. Do not add uniform
spacing to a group that intentionally uses different distances between items.

Forms and destructive confirmations share `showAppModal` and `AppModal`.
Below 600 logical pixels they open as bottom sheets; wider screens use dialogs.
Mobile form content scrolls independently from its action buttons and accounts
for keyboard and system insets. Editors disable dragging/barrier dismissal and
block back navigation while a save is pending. Platform date/time pickers retain
their standard behavior.

## Responsibilities

**Models** describe data. `HomeData`, `EventData`, `DivisionData`, and `TaskData`
are named Dart records, so screens use `data.tasks` instead of positional casts.
Individual Supabase records retain their existing `DbRow` map format, which also
supports partial form updates. This is not an ORM or a full set of typed entity
classes. `Field` describes the existing generic editor's inputs.

**Controllers** coordinate feature operations and return data. They do not import
Flutter, display dialogs, navigate, or hold a `BuildContext`. They filter event
data, construct membership/task writes, and update in-memory records only after
persistence succeeds.

**Requests** hold reusable validation and normalization. `RecordRequest` checks
field values, limits submission to declared fields, checks event dates, and
converts deadlines to UTC. `AttachmentRequest` checks file size and content type.
Supabase constraints, RLS, and Edge Function validation remain authoritative;
client validation is for feedback, not authorization.

**Services** own external effects. `CmsService` contains database queries, the
user-management Edge Function, storage primitives, and realtime subscriptions.
`AuthService` resolves username login and authenticates. `AttachmentService`
inserts each upload separately. Definite database rejection triggers cleanup;
uncertain network failures retain the file to avoid deleting a committed upload.
Cleanup failures are surfaced to the user.

**UI** owns widget lifecycle and interaction. Pages invoke controllers, await
results, and update visual state. Cards accept data and callbacks rather than
calling Supabase. The auth gate observes the Supabase session and constructs the
authenticated page. All data pages unsubscribe from realtime on disposal.

## Example flow

```text
EventPage -> record editor -> RecordRequest -> EventController.saveMember
          -> CmsService.save -> Supabase
```

To add a feature, put its persistence in a service, its coordination in a feature
controller, and its input checks in a request. Return a named result when loading
multiple collections. Extract composed UI when it has a distinct responsibility;
use Flutter's existing widgets directly for primitives that need no customization.

## Verification

```sh
flutter test --no-pub
dart analyze lib test
flutter build web --no-pub
```

`test/refactor_test.dart` uses an in-memory service to exercise filtering,
validation, failure handling, upload compensation, and reusable UI callbacks and
alignment without touching the live database.

All data pages subscribe through `CmsService.watchData`. Notifications are
coalesced, channels have unique names, and each page unsubscribes on disposal.
A subscription/reconnection and app resume trigger a fresh read. Detail-page
results include the current parent records, profile, and users so titles and
permissions do not depend on navigation snapshots. Missing or inaccessible
records produce an unavailable state. Open forms retain their original values
and task version, so realtime updates cannot silently overwrite a draft.

Load futures attach an error handler immediately (`ignore`) to avoid unhandled
fast failures before the next frame; FutureBuilder still receives and displays
the error.

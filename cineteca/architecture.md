---
ai_read_when: Read this when reviewing iOS architecture decisions across presentation patterns, domain/data boundaries, and interface vs implementation module design.
---

# Architecture

iFood iOS architecture baseline: Google app-architecture principles adapted to iOS, with default VIP (UIKit) / MVVM (SwiftUI) presentation, repository-first data design, and taxonomy-safe modularization.

- **Goal:** maintainable features with clear responsibilities, low coupling, and predictable module dependencies.
- **Use when:** creating new features, splitting modules, migrating legacy code, or reviewing architectural decisions.

## Principles & Guardrails

- Follow separation of concerns, SSOT, and unidirectional data flow from Google app architecture.
- VIP (UIKit) and MVVM (SwiftUI) are defaults, not hard mandates. Alternative patterns are fine when responsibilities are clear, boundaries are explicit, and the feature is easy to test.
- UI renders state and forwards user events — no business rules in UI.
- **Repository-first:** the repository is the default and only required data boundary. Start every feature with a repository. `UseCase` and `DataSource` are optional layers — only add them when they earn their place:
  - **UseCase is optional.** Only introduce one when there is real orchestration to perform: validation, policy checks, multi-repo composition, or flow decisions. If a use case only forwards a single repository call, it adds no value — delete it.
  - **DataSource is optional.** Only introduce one when the repository must manage more than one data origin (e.g., remote + local cache) or when source-specific integration logic is complex enough to warrant its own type. If there is a single source, keep the storage logic inside the repository itself.
  - Remove premature layers aggressively. When in doubt, start without the extra layer and extract it later if a clear need emerges.
- Use cases are stateless and expose one primary `execute(...)` API. If one type needs many unrelated public methods, use a service abstraction instead.
- Communication chain: `Presentation -> (UseCase or Repository contract) -> Repository -> (optional) DataSource`. DataSources must not call UseCases or UI.
- No reactive architecture requirement.
- Use interface-first module imports (`*Interface`) whenever available. Never import implementation modules across features.
- Assign one owner for UI state; expose immutable/read-only state. Keep infra feature-agnostic. Keep utils generic and dependency-light.

### When to add layers

The default choice is **repository only** — no use case, no data source. Add layers only when the situation demands it.

| Situation | Action |
|---|---|
| Single backend call, simple mapping | Repository only — skip use case and data source. **This is the default.** |
| Single data source (API, or cache) | Keep storage logic inside the repository — skip data source. |
| Same business rule reused across multiple presenters/viewmodels | Introduce a use case. |
| Validation, policy checks, or multi-repo composition needed | Introduce a use case. |
| Remote + local cache needed | Orchestrate in repository; add data sources only if the source-specific logic is complex enough to justify separate types. |
| API model shape diverges from domain entity | Add DTO and map at data boundary (inside the repository). |
| Use case only forwards one repository call | Remove it — it adds no value. |
| Data source wraps a single source with no extra logic | Remove it — inline the logic in the repository. |
| Boilerplate with no clear behavior split | Remove premature layers. |

## Layer Contract

| Layer | Owns | Depends on | Must not own |
|---|---|---|---|
| Presentation | UI state, rendering, user events, navigation triggers | Domain + Data contracts via interfaces | Business rules, persistence/network details |
| Domain (optional) | Entities, business rules, repository interfaces, optional use cases | Domain entities/contracts and repository interfaces | UIKit/SwiftUI, API/DB frameworks |
| Data | Repository implementations, optional data sources, DTO mapping, persistence/network | Infra + utils + interface contracts | UI concerns, direct view logic |

### Read models and projections

Not every domain struct is an entity. An entity has a stable identity, lifecycle,
and behavior or invariants that must be preserved. A query result or screen
projection should not be persisted as an entity merely because it has a
dedicated struct.

`FilmStatsHistory` is a read model (an immutable aggregate/projection), not a
persistent entity. It holds the years with rated films (the current year is always
included), one `FilmStats` per year and an all-time `FilmStats`. Yearly stats carry
monthly activity; all-time stats carry yearly activity. It has no independent
identity, lifecycle, or persistence requirements.

`FirestoreStatsRepository` builds the whole history at once from the Firestore
movie activity repository, grouping rated activities by the year of `ratedAt`.
Reviews count per year only for films rated in that year; all-time counts every
review. The Stats interactor only keeps the selected period (scene state); switching
periods re-reads the repository's cached history and does not refetch. The
selection resets to the current year whenever a fetch starts without cache. Reviews and profile data are persisted in the authenticated user's
Firestore document tree; activity documents store ratings, favorites,
watchlist state, and movie metadata. These persistence details remain behind
repository protocols and are not exposed to Presentation.

`UserRepository` composes persisted reviews with rated activities when building
the `User` read model. This allows a rating without comment to appear in the
profile review cards without creating a separate review document or duplicating a review
that already has text.

Repositories that back tab scenes keep their last result in memory with
`UserScopedCache<Value>`, keyed by the Firebase UID: `UserRepository` exposes
`cachedCurrentUser()`, `MovieActivityRepository` exposes `cachedActivities()` and
`StatsRepository` exposes `cachedFilmStatsHistory()` (also discarded when the
calendar year changes). These caches are read-only snapshots of the last fetch:
writes do not update them, and read-only scenes always refetch after rendering the
cached value. Edit Profile is the exception: it fills its form from
`cachedCurrentUser()` and fetches only when there is no cached value, so a late
response cannot overwrite user input. Interactors keep only scene state (selected tab, period or genre) and read
data back from the repository cache instead of holding their own copy. A cached value is only returned
while that UID is still signed in, so it is hidden after sign-out and never served
to another account, without scene involvement; account deletion clears the user
cache. Read-only scenes use the
cache to render immediately and still fetch to revalidate. A fetch that finishes
after the session changed throws `AuthenticationError.userNotAuthenticated` instead
of returning or caching the previous account.

The profile's favorite film is a separate `users/{uid}` field managed by
`UserRepository.updateProfile`. It is selected through the Edit Profile search
dialog and persisted with the scene's Save action; it must not be inferred from
`users/{uid}/activities/{movieId}.isFavorite`.

The profile photo is part of the same `updateProfile` call, as a
`UserAvatarUpdate` (`unchanged`, `replace` or `remove`). `FirestoreUserRepository`
uploads the JPEG to `users/{uid}/avatar/{uuid}.jpg` in Firebase Storage before
writing `users/{uid}.avatarURL`, and deletes the other files in that folder only
after the write succeeds. Storage and Firestore are not atomic: a leftover file is
removed by the next photo change or by account deletion. File names are unique,
so a cached image never shows a previous photo. Presentation owns the pickers and
the image downscaling, and never touches the Storage SDK.

The editable username is stored normalized in `users/{uid}.username` and
reserved in `usernames/{username}`. `FirestoreUserRepository` updates both
documents in one transaction, and Firestore rules require the reservation to
belong to the authenticated UID before accepting the profile write. Presentation
shows the normalized value with an `@` prefix.

The Home scene reads the featured movie's activity from
`MovieActivityRepositoryProtocol` and updates its watchlist through
`upsertMetadata` plus `setWatchlist`. The visual state is returned through the
VIP Presenter and is not persisted by the View.

`FirestoreMovieActivityRepository` writes each activity change with a single
`updateData` call and builds the returned `MovieActivity` from the Firestore
local cache, falling back to the server when the document is not cached.

Movie Recommendation follows the same repository-first boundary. The
`MovieRecommendationRepositoryProtocol` hides the Firebase callable
`recommendMovie`; the Cloud Function validates the request, asks Gemini for
movie suggestions, confirms them on TMDB, and returns one confirmed movie ID
plus explanation. If none is confirmed after a second round, the call
fails. The iOS repository then fetches canonical movie details from
the existing `MovieRepositoryProtocol`. A registered Firebase Auth account is
required by the callable; App Check enforcement is temporarily disabled in
development and must be re-enabled before production. The server reads the user's
rated movie IDs to exclude them, and stores only a hashed-UID daily-quota
state.

Release notifications are local and have no server component.
`ReleaseNotificationRepository` is an actor that composes the watchlist
(`MovieActivityRepositoryProtocol`) with TMDB release dates
(`MovieRepositoryProtocol.fetchReleaseDate`) and owns the notices, read state and
preference, stored in `UserDefaults` per Firebase UID. `synchronize()` calls run
one at a time, so a watchlist change made during a sync is always picked up by the
next one. `AppDependencies` triggers it on session and watchlist changes, and
`SceneDelegate` when the app becomes active; scenes never trigger it. The
repository posts `releaseNoticesDidChange`, which Home observes to update the premieres button
and Premieres observes to reload its selected tab while visible.
The Premieres calendar does not use this repository for its movies: it reads
`MovieRepositoryProtocol.fetchTheatricalReleases`, which loads one month at a time
and keeps it in `MovieReleasesCache` for 6 hours, keyed by language, region and
period. Watchlist highlights come from `MovieActivityRepositoryProtocol`.
`ReleaseNotificationScheduler` (Application) is the only type that schedules
through `UserNotifications`, because it needs localized text. `AppDelegate`
handles notification taps and keeps the movie ID until the root is installed.

The Lists scene reads the `MovieActivityRepositoryProtocol.fetchActivities()`
snapshot and projects it into three presentation tabs: `isInWatchlist`,
`isFavorite`, and `isRated` (the latter means a rating and `ratedAt` exist).
Its Router opens Movie Details through `MovieDetailsBuilding`, and the scene
reloads the activity snapshot when it appears again so changes made in Movie
Details are reflected.

The MovieCatalog scene is opened from a Home carousel through
`MovieCatalogBuilding`. Home passes both the localized section title and the
typed `MovieCollectionCategory`; the title is display-only, while the
category selects the paginated repository request. MovieCatalog loads the
category independently, presents its own grid view models, requests additional
pages only after the user taps the button at the end of the grid, and opens
Movie Details through `MovieDetailsBuilding`. The Interactor keeps the IDs
already presented so repeated movies returned by TMDB are not shown again.

Removing a Rated item uses `unrateMovie(for:)` at the repository boundary.
That operation clears the rating and date, removes the dependent activity
favorite, and deletes the review fields from the activity document; an existing watchlist
flag is preserved. Watchlist and Favorites removal use the existing toggle
operations.

`FirestoreMovieActivityRepository` scopes every personal read and write to
`users/{uid}/activities/{movieId}`. The Firestore security rules repeat this
boundary server-side, so client-side repository checks are not the only
protection. There is no launch-time reset.

Authentication is modeled separately from the scenes through
`AuthRepositoryProtocol`, `AuthenticationProviderProtocol` and
`AuthenticationGateProtocol`. `AuthenticationCoordinator` composes provider
implementations (currently e-mail/password, with other providers available as
future integrations) and replays one pending protected action
after successful login, allowing Google to be added without changing feature
repositories or scene contracts.
The Profile and Account scenes receive `AuthRepositoryProtocol` for the
explicit sign-out action; signing out changes the Firebase session state without
deleting the user's Firestore data.
Account deletion calls `AuthRepositoryProtocol.reauthenticate(password:)` before
`UserRepositoryProtocol.deleteCurrentUserData()` and `deleteAccount()`, so no
data is deleted until Firebase accepts the password. The steps are not atomic,
but the flow can be repeated after a failure.

`AppDelegate` initializes `FirebaseApp` before constructing `AppDependencies`;
repositories must therefore only be created after the Firebase default app is
configured. `SceneDelegate` owns the scene window and installs the root
`MainTabBarController` after the dependencies are ready.

The e-mail/password sign-up flow keeps profile creation inside
`FirebaseAuthRepository`. After Firebase Authentication creates the account,
the repository atomically reserves the normalized username in
`usernames/{username}`. If profile creation fails, it removes partial profile
data and rolls back the newly created account before presenting the error.
Existing authenticated accounts remain supported through the repository's lazy
initialization path.

The Authentication scene follows the full UIKit Clean Swift cycle:
`AuthenticationViewController` forwards user events to
`AuthenticationInteractor`, `AuthenticationPresenter` maps responses back to
display models, and `AuthenticationRouter` handles dismissal. The
`AuthenticationCoordinator` remains outside the scene as the composition and
pending-action boundary.

Domain read models must contain domain data only. Localization, UIKit colors,
layout choices, and other visual concerns belong to the Presenter or View.

Application preferences that are shared by repositories and Presentation belong
in `Domain/Preferences`, not in `Domain/Models`. `AppLanguage` is a
value-based configuration type, not an entity, and so is
`ReleaseNotificationPreference`. The `Models` folder is
reserved for business entities and domain read models; `Preferences` makes the
configuration role explicit.

## Presentation Patterns

### UIKit: VIP

Flow: `ViewController -> Interactor -> Presenter -> ViewController`.

- `Interactor` is the main orchestrator (business decisions, logging, analytics, routing decisions).
- `Presenter` is optional for trivial mappings; use when formatting logic is non-trivial.
- `Router` is optional; simple scenes can navigate directly with RouterService contracts.
- Keep detached `View` objects — avoid bloated `UIViewController` classes.

Lists follows the same VIP cycle. Its Interactor owns the selected tab and the
activity snapshot, its Presenter filters and formats `MovieActivity` values into
scene view models, and its View forwards tab, card, retry, and remove actions.

VIP scene protocols follow the responsibility of the receiving component:

- `*BusinessLogic` is declared with and implemented by the Interactor.
- `*PresentationLogic` is declared with and implemented by the Presenter.
- `*DisplayLogic` is declared in the ViewController file and implemented by the ViewController.
- `*RoutingLogic` is declared with and implemented by the Router.

The Presenter holds a weak reference to `*DisplayLogic`, but does not own the
display protocol. This keeps the ViewController's input contract beside the
component that receives and renders its ViewModels.

MovieCatalog follows the same VIP cycle as Lists. Its View emits back, retry,
load-more and movie-selection actions; its Interactor loads one movie category
and guards paginated requests; its Presenter maps `Movie` into catalog-card
view models; and its Router owns only the transition to Movie Details. The
shared `ChipFilterView` lives in `Presentation/UI`; MovieCatalog keeps it
outside the scrolling grid and filters the loaded cards locally.

### SwiftUI: MVVM

- `ViewModel` holds state and orchestrates presentation behavior; `View` stays display-focused and binds via `@ObservedObject` / `@StateObject`.
- Use `HostingViewController` to bridge UIKit navigation and SwiftUI screens.
- Keep RouterService-based navigation; avoid SwiftUI-native navigation as architectural default.

## Naming Conventions

### Domain & Data

| Type | Protocol | Implementation | File |
|---|---|---|---|
| Repository | `<Name>RepositoryProtocol` | `<Name>Repository` | `<Name>Repository.swift` |
| DataSource (optional) | `<Name><Source>DataSourceProtocol` | `<Name><Source>DataSource` | `<Name><Source>DataSource.swift` |
| UseCase (optional) | `<DoSomething>UseCase` | `<DoSomething>` | `<DoSomething>UseCase.swift` |
| Service | `<Name>ServiceProtocol` (optional) | `<Name>Service` | `<Name>Service.swift` |
| DTO/Response | n/a | `<Name>DTO` / `<Name>Model` | `<Name>DTO.swift` / `<Name>Model.swift` |

### VIP (UIKit)

| Component | Protocol | Implementation | File |
|---|---|---|---|
| View controller | `<Scene>DisplayLogic` | `<Scene>ViewController` | `<Scene>ViewController.swift` |
| Interactor | `<Scene>BusinessLogic` | `<Scene>Interactor` | `<Scene>Interactor.swift` |
| Presenter | `<Scene>PresentationLogic` | `<Scene>Presenter` | `<Scene>Presenter.swift` |
| Router | `<Scene>RoutingLogic` | `<Scene>Router` | `<Scene>Router.swift` |
| Scene models | n/a | enum `<Scene>Models` (nested Request/Response/ViewModel) | `<Scene>Models.swift` |

### Composition Root and scene builders

`AppDependencies` is the composition root. It creates the concrete repositories,
services, and scene-building dependencies, then injects abstractions into the
presentation layer.

Each scene has a `Configurator` for wiring its local VIP cycle:

```text
Configurator → ViewController + Interactor + Presenter + Router
```

When a Router needs to create another scene, it must depend on that scene's
`<Scene>Building` protocol instead of calling the destination Configurator
directly. The builder is implemented by `AppDependencies` and delegates the
concrete construction to the destination Configurator.

```swift
protocol MovieDetailsBuilding {
    func makeMovieDetails(movieId: Int) -> UIViewController
}

protocol MovieCatalogBuilding {
    func makeMovieCatalog(category: MovieCollectionCategory, title: String) -> UIViewController
}

final class MovieDetailsRouter {
    private let movieDetailsBuilder: MovieDetailsBuilding
}
```

This keeps navigation code independent from concrete dependency wiring and
makes Routers straightforward to test with a spy builder.

The Search scene supports two selection behaviors without duplicating its UI:
`openDetails` routes the selected film to Movie Details, while `selectMovie`
returns the selected film through `SearchSelectionDelegate`. Edit Profile uses
the latter behavior when presenting Search as a dialog. The selection behavior
is explicit in the scene configuration, so the regular Search flow does not
depend on an optional callback.

Use a builder when a scene is created by another scene's Router. Scenes created
directly by the initial composition (for example, root tabs) do not need a
builder solely to be instantiated.

#### Scene models: namespace

`<Scene>Models` is always an `enum` used as a namespace — never a `struct` you instantiate. Every type that belongs to the scene lives **inside** that enum. Do not declare scene view models, row models, or scene-only actions at module root (`struct FeaturedViewModel { … }` next to `HomeModels`).

Two layers:

1. **Use-case envelope** — nested in the use case: `<Scene>Models.<UseCase>.Request`, `.Response`, `.ViewModel`. This is the VIP cycle payload.
2. **Subview / row view models** — nested in the scene enum as siblings of the use cases, e.g. `HomeModels.FeaturedViewModel`, `MovieDetailsModels.CastViewModel`. Inside the namespace, drop the scene prefix (`CastViewModel`, not `MovieDetailsCastViewModel`).

Scene-only enums follow the same rule (`ProfileModels.Setting`, `LegalModels.LinkAction`, `SearchModels.DisplayMode`).

```swift
enum HomeModels {
    enum FetchContent {
        struct Request {}

        enum Response {
            case content(featured: Movie, nowPlaying: [Movie])
            case error
        }

        enum ViewModel {
            case content(Content)
            case error

            struct Content {
                let featured: FeaturedViewModel
                let nowPlaying: [MovieCardViewModel]
            }
        }
    }

    struct FeaturedViewModel {
        let movieId: Int
        let title: String
        let backdropURL: URL?
    }

    struct MovieCardViewModel {
        let id: Int
        let title: String
        let posterURL: URL?
    }
}
```

**Do not share a scene view model across scenes.** Identical fields today are not a reason to share the type. Profile and Stats both show films / hours / reviews; each still owns its model (`ProfileModels.StatsViewModel`, `StatsModels.SummaryViewModel`). Sharing would make Stats depend on Profile's namespace.

**Shared UI** (`Presentation/UI/`) is the exception. A reused view owns its own nested `ViewModel` (`StatCardsView.ViewModel`). Presenters still emit **scene** models. The scene content view maps to the UI component at the view boundary — that mapping is the only coupling.

```swift
statsView.configure(
    viewModel: .init(
        filmsCount: content.stats.filmsCount,
        hoursWatched: content.stats.hoursWatched,
        reviewsCount: content.stats.reviewsCount
    )
)
```

Put a view in `Presentation/UI/` only when **two or more scenes** compose it. One scene → `<Scene>/Subviews/`.

The current shared presentation components include `ErrorStateView`,
`BackNavigationErrorView` (My Reviews, Account and Edit Profile),
`AvatarImageView` (Profile, Account and Edit Profile), `ChipCell`
(composed by Home and Search) and `ChipFilterView` (Home, MovieCatalog and Stats).
`ChipFilterView` is generic: it receives option titles and a selected index and
reports `didSelectOption(at:)`; each scene maps the index to its own meaning
(genre, period). Scene-specific implementations
remain under their owning scene's `Subviews/` folder.

#### Scene models: content + error

When a use case can succeed with data or fail, **unify `content` and `error` in a single enum** for both `Response` and `ViewModel`. Keep `loading` as a separate use case when the UI needs a distinct loading state.

```swift
enum FetchContent {
    struct Request {}

    enum Response {
        case content(featured: Movie, nowPlaying: [Movie], /* ... */)
        case error
    }

    enum ViewModel {
        case content(Content)
        case error

        struct Content {
            let featured: FeaturedViewModel
            let nowPlaying: [MovieCardViewModel]
            // ...
        }
    }
}

enum Loading {
    struct ViewModel {}
}
```

`FeaturedViewModel` and `MovieCardViewModel` in this snippet are nested types of `<Scene>Models`, not file-level structs. See **Scene models: namespace** above.

**Do:**
- One presenter method per unified flow (e.g. `presentFetchContent(response:)`)
- One display method on the view controller (e.g. `displayFetchContent(viewModel:)`)
- `switch` on the enum in Presenter, ViewController, and View

**Don't:**
- Separate `ErrorState` enums with empty `ViewModel` structs
- Split `presentContent` / `presentError` or `displayContent` / `displayError` for the same flow
- Merge `loading` into the content/error enum — it represents transient UI state, not a fetch outcome

Use cases that only show/hide filters, navigate, or submit without a content/error outcome (e.g. `ShowFilters`) do not need this pattern.

### MVVM (SwiftUI)

| Component | Naming |
|---|---|
| ViewModel protocol | `<Scene>ViewModelProtocol: ObservableObject` |
| ViewModel class | `<Scene>ViewModel` |
| View | `<Scene>View` |
| Feature builder | `<Scene>Feature` |
| UIKit bridge | `<Scene>HostingViewController` or shared `HostingViewController` |

## Examples

### Repository only (default) — single source, no extra layers:

```swift
protocol AccountRepositoryProtocol {
    func fetchAccount() async throws -> Account
}

final class AccountRepository: AccountRepositoryProtocol {
    private let httpClient: HTTPClientProtocol

    init(httpClient: HTTPClientProtocol) {
        self.httpClient = httpClient
    }

    func fetchAccount() async throws -> Account {
        let dto: AccountDTO = try await httpClient.request(.get, path: "/account")
        return Account(id: dto.id, name: dto.name)
    }
}

struct AccountDTO: Decodable {
    let id: String
    let name: String
}
```

> This is the starting point for every feature. No use case, no data source — just a repository behind a protocol. Add layers later only if a concrete need appears.

### UseCase (optional) — orchestrates multiple repositories with a business rule:

```swift
protocol AddCartItemUseCase {
    func execute(params: AddCartItemParams) async throws -> Cart
}

struct AddCartItemParams {
    let item: CartItem
}

enum AddCartItemError: Error {
    case unavailableItem
}

final class AddCartItem: AddCartItemUseCase {
    private let cartRepository: CartRepositoryProtocol
    private let inventoryRepository: InventoryRepositoryProtocol

    init(
        cartRepository: CartRepositoryProtocol,
        inventoryRepository: InventoryRepositoryProtocol
    ) {
        self.cartRepository = cartRepository
        self.inventoryRepository = inventoryRepository
    }

    func execute(params: AddCartItemParams) async throws -> Cart {
        let isAvailable = try await inventoryRepository.isAvailable(itemID: params.item.id)
        guard isAvailable else {
            throw AddCartItemError.unavailableItem
        }

        let currentCart = try await cartRepository.currentCart()
        let updatedCart = currentCart.adding(params.item)
        return try await cartRepository.save(cart: updatedCart)
    }
}
```

> A use case earns its place here because it composes two repositories and contains a business rule (availability check). If it only forwarded a single repository call, it should be removed.

### Repository + DataSource (optional) — multiple sources justify the split:

```swift
protocol AccountRepositoryProtocol {
    func fetchAccount() async throws -> Account
}

final class AccountRepository: AccountRepositoryProtocol {
    private let apiDataSource: AccountAPIDataSourceProtocol
    private let cacheDataSource: AccountCacheDataSourceProtocol

    init(
        apiDataSource: AccountAPIDataSourceProtocol,
        cacheDataSource: AccountCacheDataSourceProtocol
    ) {
        self.apiDataSource = apiDataSource
        self.cacheDataSource = cacheDataSource
    }

    func fetchAccount() async throws -> Account {
        if let cached = try? await cacheDataSource.get() {
            return cached
        }
        let dto = try await apiDataSource.fetchAccountDTO()
        let account = Account(id: dto.id)
        try? await cacheDataSource.save(account)
        return account
    }
}

protocol AccountAPIDataSourceProtocol {
    func fetchAccountDTO() async throws -> AccountDTO
}

final class AccountAPIDataSource: AccountAPIDataSourceProtocol {
    func fetchAccountDTO() async throws -> AccountDTO {
        AccountDTO(id: "123")
    }
}

protocol AccountCacheDataSourceProtocol {
    func get() async throws -> Account?
    func save(_ account: Account) async throws
}

struct AccountDTO: Decodable {
    let id: String
}
```

> Data sources earn their place here because the repository orchestrates two distinct origins (API + cache). With a single source, this split would be unnecessary — keep the logic inside the repository.

## Modularization

- Prefer `Interface + Implementation` split for feature and infra modules.
- Keep `Presentation/Domain/Data` as directories inside modules first; split into separate modules only when complexity or build impact justifies it.
- Split large features by functionality before splitting by technical layer.
- `iFood` (app module) and Example App targets can import implementation modules; other libraries depend on interfaces.

### Interface vs Implementation

| Module type | Contains | Avoids | Visibility |
|---|---|---|---|
| Interface | Public protocols, shared entities/models, public routes, lightweight contracts, simple reusable views | Scene wiring, feature-specific orchestration, large concrete flows | `public` |
| Implementation | VIP/MVVM concrete classes, repo/usecase/datasource implementations, route handlers, composition code | API surface shared broadly across modules | `internal` / `private` |

- If another library needs to import it → move the contract to `Interface`.
- Multiple interface modules per implementation is valid when consumers need different public surfaces.
- Keep interface modules small and dependency-light; implementation modules behavior-rich and mostly non-public.

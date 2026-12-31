# Cineteca — Documentação do Projeto

> Documento de referência para discussão técnica com engenheiro iOS especialista.  
> Última atualização: outubro/2026.

---

## Sumário

1. [Visão geral](#1-visão-geral)
2. [Stack técnico](#2-stack-técnico)
3. [Arquitetura](#3-arquitetura)
4. [Estrutura do projeto](#4-estrutura-do-projeto)
5. [Funcionalidades](#5-funcionalidades)
6. [Modelos de dados](#6-modelos-de-dados)
7. [API e integrações](#7-api-e-integrações)
8. [Fluxos principais](#8-fluxos-principais)
9. [Estado e concorrência](#9-estado-e-concorrência)
10. [Navegação](#10-navegação)
11. [Localização](#11-localização)
12. [UI e convenções](#12-ui-e-convenções)
13. [Build e setup](#13-build-e-setup)
14. [Gaps e pontos de discussão](#14-gaps-e-pontos-de-discussão)
15. [Diagramas UML — Use Cases](#15-diagramas-uml--use-cases)
16. [Diagramas UML — Arquitetura](#16-diagramas-uml--arquitetura)

---

## 1. Visão geral

**Cineteca** é um app iOS nativo de catálogo e descoberta de filmes, integrado à API do [The Movie Database (TMDB)](https://www.themoviedb.org/).

| Aspecto | Detalhe |
|---|---|
| **Propósito** | Exibir filmes populares, em cartaz, em breve, em alta e mais bem avaliados, com filtro por gênero |
| **Público** | App pessoal/portfólio com UI dark polida |
| **Estado atual** | Home, Search, Movie Details, Lists, Stats e Profile implementadas |
| **Bundle ID** | `com.gilson.cineteca` |
| **Versão** | 1.0 (1) |
| **iOS mínimo** | 17.0 |

### O que o app faz hoje

- Carrega gêneros e 4 listas de filmes do TMDB (gêneros primeiro, filmes em paralelo)
- Exibe hero em destaque, filtro de gênero por chips, 3 seções horizontais e card promocional
- Filtra por gênero **no cliente** (sem nova chamada à API)
- Suporta pull-to-refresh, skeleton loading e tela de erro com retry
- Localiza UI em `en` e `pt-BR`; nomes de gênero vêm da API no idioma configurado
- Permite avaliar filmes, adicionar reviews, favoritar e adicionar filmes à watchlist
- O botão Watchlist do filme em destaque persiste a alteração no Firestore e atualiza o estado visual do hero
- Exibe perfil, estatísticas e reviews recentes do usuário
- Oferece recomendações por momento ou pela combinação de dois filmes para
  pessoas autenticadas
- Na tela de recomendação, os modos aparecem em abas com ícone e indicador
  amarelo; no modo “Combinar filmes”, os dois slots são exibidos lado a lado
  como cards com imagem e título, mantendo seleção, troca e remoção do filme.
- Persiste dados autenticados por UID no Firebase Authentication e Firestore

### O que ainda não faz

- Notificações push enviadas por servidor (os avisos de estreia são locais)
- CI/CD

---

## 2. Stack técnico

| Camada | Tecnologia |
|---|---|
| Linguagem | Swift 5.0 |
| UI | UIKit (100% programático, sem Storyboards) |
| Layout | [Cartography](https://github.com/robb/Cartography) 4.x (Auto Layout DSL) |
| Arquitetura de apresentação | VIP (View-Interactor-Presenter) |
| Networking | `URLSession` + `async/await` |
| Concorrência | `Task`, `actor` (cache de gêneros), `MainActor` para UI |
| Injeção de dependências | Manual via `AppDependencies` + `Configurator` por cena |
| Localização | `Localizable.strings` + enum type-safe `Strings` |
| Dependências externas | SPM (Cartography e Firebase iOS SDK) |
| Persistência | Firebase Authentication + Firestore por UID |
| Recomendação de filmes | Firebase Callable Functions + TMDB + Gemini |

### Frameworks Apple utilizados

`UIKit`, `Foundation`, `PhotosUI`, `AVFoundation`, `FirebaseAuth`,
`FirebaseFirestore` e `FirebaseStorage` — sem SwiftUI,
Combine, Core Data ou Keychain. `UserDefaults` guarda só preferências e avisos
locais.

### Baseline arquitetural

O projeto segue as diretrizes documentadas em `architecture.md`, alinhadas ao padrão iFood iOS:

- **Repository-first**: repositório é a única fronteira obrigatória de dados
- **UseCase e DataSource são opcionais** — não usados neste projeto
- **Sem framework reativo** (Combine/RxSwift)
- VIP para UIKit; MVVM seria o padrão para SwiftUI (não aplicável aqui)

---

## 3. Arquitetura

### 3.1 Camadas

```
┌─────────────────────────────────────────────────────────┐
│                    PRESENTATION                         │
│  VIP: ViewController ↔ Interactor ↔ Presenter ↔ View   │
│  + Router (stub) + Configurator (DI da cena)           │
├─────────────────────────────────────────────────────────┤
│                      DOMAIN                             │
│  Entidades (Genre, Movie, MovieDetails)                │
│  Protocolos de repositório (Movie, Genre)              │
├─────────────────────────────────────────────────────────┤
│                       DATA                              │
│  Repositórios, Responses, Endpoints, NetworkService      │
├─────────────────────────────────────────────────────────┤
│                   APPLICATION                           │
│  AppDependencies (composition root), LocaleProvider        │
└─────────────────────────────────────────────────────────┘
```

| Camada | Responsabilidade | Depende de |
|---|---|---|
| **Presentation** | UI, eventos do usuário, formatação para exibição | Protocolos de Domain/Data |
| **Domain** | Entidades e contratos (`*RepositoryProtocol`) | Nada de UIKit ou networking |
| **Data** | Implementação de repositórios, Responses da API, HTTP | Infra de rede |
| **Application** | Wiring global do app | Todas as camadas |

### 3.2 Padrão VIP na cena Home

```
User Action
    ↓
HomeViewController (DisplayLogic)
    ↓
HomeInteractor (BusinessLogic)     ← orquestração, cache, filtro
    ↓
HomePresenter (PresentationLogic)  ← Movie → ViewModel
    ↓
HomeViewController.display*()
    ↓
HomeView + Subviews                ← renderização pura
```

| Componente | Arquivo | Papel |
|---|---|---|
| `HomeViewController` | `HomeViewController.swift` | Implementa `HomeDisplayLogic`; encaminha eventos ao Interactor |
| `HomeInteractor` | `HomeInteractor.swift` | Lógica de negócio: fetch paralelo, cache, filtro por gênero e atualização da Watchlist do destaque |
| `HomePresenter` | `HomePresenter.swift` | Mapeia `Movie` → `FeaturedViewModel`, `MovieCardViewModel` |
| `HomeRouter` | `HomeRouter.swift` | Navega para Movie Details e abre trailer no YouTube |
| `HomeConfigurator` | `HomeConfigurator.swift` | Monta e injeta dependências da cena |
| `HomeView` + subviews | `HomeView.swift`, `Subviews/` | Views desacopladas; delegates para eventos |

### 3.3 Repository-first (sem UseCase)

```swift
// Fluxo típico de dados
HomeInteractor
    → GenreRepository.genres()  // actor com cache; retorna [Genre]
    → MovieRepository.fetchNowPlaying(genres:)
        → NetworkService.request(MovieEndpoint.nowPlaying)
        → MovieResponse.toDomain(genreLookup:)
```

**Por que não há UseCase?** As regras de negócio (filtro por gênero, resolução do featured e atualização da Watchlist) vivem no `HomeInteractor`, que já orquestra os repositórios necessários. Um UseCase que apenas repassasse chamadas ao repositório não agregaria valor — conforme `architecture.md`.

### 3.4 Composition Root

`AppDependencies` é o único ponto de montagem global:

```swift
AppDependencies()
    → NetworkService (TMDB, Bearer token)
    → LocaleProvider
    → GenreRepository (actor)
    → MovieRepository
    → MainTabBarController
```

Cada cena tem seu próprio `Configurator` para o wiring VIP local. O
`Configurator` monta `ViewController`, `Interactor`, `Presenter` e `Router`;
ele não deve ser chamado diretamente por outro Router.

Quando um Router precisa abrir outra cena, recebe o protocolo
`<Scene>Building` correspondente. Os builders ficam na camada `Application` e
são implementados pelo `AppDependencies`, que delega a criação ao
`Configurator` da cena de destino:

```text
ProfileRouter
    → AccountBuilding
    → AppDependencies
    → AccountConfigurator
    → AccountViewController
```

Builders são necessários para cenas criadas por outros Routers. Cenas criadas
diretamente pela composição inicial, como as tabs raiz, não precisam de um
builder apenas para serem instanciadas.

---

## 4. Estrutura do projeto

```
cineteca/
├── cineteca.xcodeproj/
└── cineteca/
    ├── AppDelegate.swift                 # Firebase e composição inicial
    ├── SceneDelegate.swift               # UIWindow e ciclo de vida da cena
    ├── Info.plist
    ├── Keys.plist                        # ⚠️ Gitignored — API_KEY do TMDB
    │
    ├── Application/
    │   ├── AppDependencies.swift         # Composition root
    │   ├── SceneBuilders.swift           # Contratos de criação das cenas
    │   └── LocaleProvider.swift          # Device locale → TMDB language
    │
    ├── Domain/
    │   ├── Models/
    │   │   ├── Genre.swift               # Entidade de domínio
    │   │   ├── Movie.swift               # Entidade de domínio
    │   │   └── MovieDetails.swift        # Entidade de domínio (+ cast, crew, providers)
    │   └── Repositories/
    │       ├── MovieRepositoryProtocol.swift
    │       └── GenreRepositoryProtocol.swift
    │
    ├── Data/
    │   ├── Auth/
    │   │   ├── FirebaseConfiguration.swift
    │   │   ├── FirebaseAppCheckProviderFactory.swift
    │   │   └── FirebaseAuthRepository.swift
    │   ├── Endpoints/
    │   │   ├── MovieEndpoint.swift
    │   │   └── GenreEndpoint.swift
    │   ├── Models/
    │   │   ├── MovieResponse.swift         # Response + mapping → Movie
    │   │   ├── MovieDetailsResponse.swift  # Response + mapping → MovieDetails
    │   │   ├── TMDBDate.swift              # Conversão de datas no formato do TMDB
    │   │   └── GenreResponse.swift         # Response + mapping → Genre
    │   ├── Networking/
    │   │   ├── NetworkService.swift
    │   │   ├── NetworkConfiguration.swift
    │   │   ├── URLRequestBuilder.swift
    │   │   ├── HTTPMethod.swift
    │   │   ├── NetworkError.swift
    │   │   ├── APIKeys.swift
    │   │   └── ParameterEncoding.swift
    │   └── Repositories/
    │       ├── MovieRepository.swift
    │       ├── FirebaseMovieRecommendationRepository.swift
    │       └── GenreRepository.swift   # actor
    │
    ├── Presentation/
    │   ├── Helpers/
    │   │   ├── Strings.swift             # Chaves type-safe
    │   │   ├── HapticFeedback.swift
    │   │   ├── ShimmerView.swift
    │   │   ├── ImageCache.swift
    │   │   └── UIImageView+AsyncLoad.swift
    │   └── Scenes/
    │       ├── TabBar/
    │       │   ├── MainTabBarController.swift
    │       │   └── SwipeBackNavigationController.swift
    │       ├── Home/                     # Cena Home (VIP)
    │       │   └── ...
    │       ├── MovieCatalog/             # Catálogo completo de uma seção da Home (VIP)
    │       │   └── ...
    │       ├── Lists/                    # Cena Lists (VIP)
    │       │   └── ...
    │       ├── Search/                   # Cena Search (VIP; busca ou seleção)
    │       │   ├── SearchConfigurator.swift
    │       │   ├── SearchViewController.swift
    │       │   └── ...
    │       ├── MovieRecommendation/     # Recomendação por IA (VIP)
    │       │   └── ...
    │       └── MovieDetails/             # Cena Movie Details (VIP)
    │           ├── MovieDetailsConfigurator.swift
    │           ├── MovieDetailsInteractor.swift
    │           ├── MovieDetailsPresenter.swift
    │           ├── MovieDetailsRouter.swift
    │           ├── MovieDetailsModels.swift
    │           ├── MovieDetailsViewController.swift
    │           ├── MovieDetailsView.swift
    │           └── Subviews/...
    │
    ├── Assets.xcassets/                  # Cores: AppBackground, CardBackground, AccentYellow, TextSecondary
    ├── en.lproj/Localizable.strings
    ├── pt-BR.lproj/Localizable.strings
    │
    ├── README.md
    ├── architecture.md
    ├── view-conventions.md
    └── DOCUMENTACAO-PROJETO.md           # Este arquivo
```

Na raiz do repositório, `functions/` contém a Callable Function
`recommendMovie`, seus testes e a configuração Node.js.

---

## 5. Funcionalidades

### 5.1 Implementadas

| Feature | Descrição | Camada principal |
|---|---|---|
| **Feed da Home** | Hero + 3 seções horizontais | `HomeView`, subviews |
| **Estado vazio das seções** | Quando uma categoria não retorna filmes, o carrossel é substituído por uma mensagem localizada | `MovieSectionView` |
| **Carregamento da Home** | 1 request de gêneros + 4 requests de filmes em paralelo | `HomeInteractor.loadContent()` |
| **Pull-to-refresh** | Invalida cache de gêneros e recarrega tudo | `HomeInteractor.refresh()` |
| **Filtro por gênero** | Chips horizontais; filtro instantâneo no cliente por `Genre.id` | `HomeInteractor`, `ChipFilterView` |
| **Detalhe do filme** | Tela VIP com overview, cast, crew, provedores de streaming/aluguel/compra/gratuitos para a região do dispositivo e filmes similares. A atribuição “Powered by JustWatch” abre o link regional de opções fornecido pelo TMDB; falha ou ausência dos dados não bloqueia os detalhes. | `MovieDetails/` |
| **Seleção de filme** | A cena Search é apresentada em diálogo com comportamento de seleção para escolher o filme favorito no Edit Profile | `Search/`, `EditProfileRouter` |
| **Filtros da Search** | Sheet com gênero, ano (range), nota mínima (slider inteiro 0–10, mesma escala TMDB/`vote_average`) e idioma; `minRating > 0` vira `vote_average.gte` sem conversão | `SearchFilters`, `SearchFiltersView`, `MovieEndpoint.discover` |
| **Trailer** | Abre YouTube (app ou web) a partir da Home ou Movie Details | `HomeRouter`, `MovieDetailsRouter` |
| **Lists** | Watchlist, Curtidos e Rated com cards, empty states, remoção e navegação para detalhes | `Lists/` |
| **Catálogo por seção** | “Ver tudo” abre uma grade paginada de Now Playing, Trending ou Top Rated; o título da tela acompanha a seção de origem, o filtro de gêneros permanece fixo no topo, categorias sem filmes exibem estado vazio e novas páginas são carregadas pelo botão no fim da grade | `MovieCatalog/`, `Presentation/UI/ChipFilterView.swift` |
| **Skeleton loading** | Shimmer placeholders no layout final, na Home e em Movie Details; com Reduzir Movimento ativo no iOS, os placeholders ficam estáticos | `HomeSkeletonView`, `MovieDetailsSkeletonView` |
| **Estado de erro** | Tela cheia com botão retry | `HomeErrorStateView` |
| **Imagens assíncronas** | Posters/backdrops do CDN TMDB e fotos de perfil, com cache em memória e em disco | `UIImageView+AsyncLoad`, `ImageCache` |
| **Localização** | UI em en/pt-BR; gêneros da API no idioma do device | `Strings`, `LocaleProvider` |
| **Recomendação por IA** | Recomenda um filme a partir de um momento textual ou de dois filmes selecionados; o Gemini sugere títulos e o TMDB confirma que existem. Filmes já avaliados pela conta não são recomendados. Limite de 10 recomendações por conta em 24h, contadas a partir do primeiro pedido; ao atingir, o app informa o horário de renovação | `MovieRecommendation/`, `functions/` |
| **Avaliação de filmes** | Nota inteira de 0 a 10, com data da avaliação | `MovieActivityRepository`, `MovieReviewView` |
| **Reviews do usuário** | Texto opcional associado à avaliação; edição sem duplicidade | `MovieActivityRepository`, `MyReviews/` |
| **Atividade do usuário** | Favoritos (exigem avaliação) e watchlist por filme | `MovieActivityRepository` |
| **Perfil e estatísticas** | Dados do usuário, filmes avaliados, horas, reviews e filme favorito; estatísticas por ano ou de todo o período, escolhidas por chips | `Profile/`, `Stats/` |

### 5.2 Seções da Home

| Seção | Fonte de dados | Comportamento |
|---|---|---|
| **Featured (hero)** | 1º filme de `/movie/popular` | Backdrop, rating, ano, chips de gênero, botões Watch Trailer / Watchlist; Watchlist é persistida via `MovieActivityRepository` |
| **Filtro de gênero** | `/genre/movie/list` + chip "All/Todos" | Ordenação alfabética; índice 0 = sem filtro |
| **Now Playing** | `/movie/now_playing` | `UICollectionView` horizontal |
| **Coming Soon** | `/discover/movie` com estreias de cinema futuras na região | Cards com a data de estreia no lugar da nota |
| **Trending** | `/trending/movie/week` | Cards com badge "Trending" |
| **Top Rated** | `/movie/top_rated` | `UICollectionView` horizontal |

A seção “Em breve”/“Coming Soon” mostra filmes com estreia de cinema a partir de amanhã na região do aparelho, dos mais populares para os menos populares, inclusive em “Ver tudo”. Filmes lançados originalmente há mais de um ano ficam de fora, para não listar relançamentos. A data inclui o ano quando a estreia não é no ano atual.

O filtro de ano da Search vai de 1990 até dois anos após o ano atual, e o intervalo padrão cobre todo esse período.

### 5.3 Estreias e notificações

- O botão de calendário da Home abre a tela “Estreias”/“Premieres” (cena `Premieres`), e Perfil > Notificações abre as preferências. As duas telas exigem conta.
- A tela Estreias tem duas abas: “Calendário”/“Calendar”, com os lançamentos de todos os filmes, e “Minha watchlist”/“My watchlist”, com “Já estrearam” e “Aguardando estreia”. Ela abre em “Minha watchlist” quando há aviso não lido e em “Calendário” nos outros casos.
- O calendário vai do mês atual até 12 meses à frente. A lista abaixo dele mostra só as estreias de cinema do mês visível na região do aparelho, agrupadas por dia. Tocar num dia filtra a lista, e “Ver mês todo”/“Show full month” remove o filtro; trocar de mês também. Dias sem estreia não são selecionáveis.
- Dias com estreia têm um ponto, amarelo quando há filme da watchlist; na lista, esse filme mostra “Na sua watchlist”/“On your watchlist” no lugar dos gêneros.
- Cada mês traz no máximo os 100 filmes mais populares, sem relançamentos de filmes com mais de um ano. O resultado fica em memória por 6 horas.
- Um filme gera aviso quando está na watchlist antes de estrear e a data de estreia chega. Filmes já lançados ao serem adicionados não geram aviso.
- A data usada é a de cinema da região do aparelho no TMDB; sem ela, a digital da região; sem nenhuma das duas, a data de lançamento geral do filme. Nesse último caso, o filme pode ainda não ter estreado na região.
- “Aguardando estreia”/“Awaiting premiere” mostra os filmes da watchlist que ainda vão estrear, da data mais próxima para a mais distante, mesmo com a notificação do iPhone desligada. Eles não contam como avisos não lidos. Um filme só aparece ali quando o TMDB informa a data, e a tela aberta se atualiza ao fim da sincronização. No dia da estreia, ele passa para “Já estrearam”.
- “Já estrearam”/“Already premiered” mostra as estreias dos últimos 15 dias, da mais recente para a mais antiga. O botão da Home exibe um ponto amarelo enquanto houver aviso não lido, e abrir a aba “Minha watchlist” marca todos como lidos. Tirar da watchlist um filme que já estreou não apaga o aviso.
- A notificação do iPhone vem desligada. A permissão do iOS só é pedida quando a pessoa liga “Estreias da minha watchlist”/“Watchlist premieres”. Com a permissão negada, a tela oferece um atalho para os Ajustes. A tela Estreias funciona mesmo com a notificação desligada.
- A notificação chega às 10h do dia da estreia, no horário do aparelho, e tocar nela abre Movie Details. São agendadas no máximo as 60 estreias mais próximas, por causa do limite do iOS.
- As datas são sincronizadas ao abrir o app, ao entrar na conta e ao alterar a watchlist, com nova consulta de cada filme no máximo a cada 6 horas. Se uma estreia mudar de data com o app fechado, a correção só acontece na próxima abertura.
- Avisos, lidos e preferência ficam só no aparelho, separados por conta; reinstalar o app ou trocar de aparelho os reinicia. Sair da conta cancela os agendamentos, e excluir a conta apaga esses dados.

### 5.4 Reviews e atividade do usuário

As avaliações e reviews são dados do usuário autenticado e são persistidos no
Firestore, separados por UID:

- A nota aceita valores inteiros de `0` a `10`; uma avaliação registra `ratedAt`.
- Um filme só pode ser favoritado depois de receber uma avaliação.
- O texto da review é opcional. Texto vazio remove a review; texto preenchido cria ou atualiza a review do filme sem duplicá-la.
- Uma avaliação sem texto também aparece no Perfil e em “Minhas reviews” como um card com a nota e os metadados do filme.
- Cards sem comentário exibem o placeholder localizado “Sem comentário escrito”/“No written comment” em estilo discreto.
- O perfil calcula filmes avaliados, horas assistidas e quantidade de reviews (com ou sem texto) a partir das atividades salvas.
- O username é editável no perfil, é normalizado em minúsculas e aceita de 3 a
  20 caracteres alfanuméricos ou `_`. O valor exibido mantém o prefixo `@`.
- A unicidade é garantida pela reserva transacional em
  `usernames/{username}`; o documento guarda o UID proprietário.
- O cadastro por e-mail e senha solicita o username antes da criação do perfil.
  O username é validado e reservado na mesma etapa; se a reserva falhar, a
  conta recém-criada e os dados temporários são removidos para que o usuário
  possa tentar novamente.
- A foto de perfil é alterada no Edit Profile, pelo botão de câmera, que abre um menu nativo com “Tirar foto”, “Escolher da galeria” e, quando há foto, “Remover foto”. “Tirar foto” só aparece em aparelhos com câmera.
- A câmera pede permissão no primeiro uso; se ela estiver negada, um aviso oferece abrir os Ajustes. A galeria usa o seletor do sistema e não pede acesso à biblioteca de fotos.
- A foto escolhida aparece imediatamente no Edit Profile, mas só é enviada ou removida ao tocar em “Salvar alterações”; cancelar ou voltar descarta a escolha. Se o envio falhar, nada do perfil é salvo e um aviso permite tentar de novo.
- Enquanto o Edit Profile salva, o botão “Salvar alterações” mostra um indicador de carregamento e os campos e demais ações do formulário ficam bloqueados até a resposta do servidor.
- A foto é convertida para JPEG com até 512 px no maior lado e sem os metadados originais, como a localização. Ela aparece no Perfil, em Conta e no Edit Profile; sem foto, o ícone padrão é exibido.
- Trocar ou remover a foto apaga os arquivos anteriores do Firebase Storage, e excluir a conta apaga todas as fotos do usuário. Se a limpeza após uma troca falhar, ela é refeita na próxima alteração de foto ou na exclusão da conta.
- O filme favorito do perfil é definido no Edit Profile, usando a busca em um diálogo, e só é persistido quando o usuário toca em “Salvar alterações”, independentemente do favorito de uma atividade de filme.
- Com um filme favorito definido, o card no Perfil é clicável e navega para Movie Details. Sem filme, o card não é clicável e orienta o usuário a tocar no lápis para escolher um em Edit Profile.
- Edit Profile abre preenchido com o perfil em cache, sem loading e sem nova busca; o loading e a busca só ocorrem quando não há cache. Diferentemente das telas de leitura, ele não atualiza em segundo plano, para não sobrescrever o que o usuário está digitando. Por isso, uma alteração feita em outro aparelho pode não aparecer se o Perfil ainda não tiver sido atualizado.
- Movie Details usa “Curtir”/“Like” para a atividade consumida pela cena Lists; isso é separado do filme favorito do perfil.
- A cena Lists exibe as atividades em três abas: Watchlist (`isInWatchlist`), Curtidos/Favorites (`isFavorite`) e Rated (`isRated`).
- Tocar em um card abre Movie Details. A lixeira remove o filme da lista atual; em Rated, desfaz a avaliação, remove o favorito dependente e exclui a review associada.
- Nos cards de Lists, arrastar da direita para a esquerda remove o filme diretamente usando o mesmo fluxo da lixeira.
- Cada aba possui um empty state próprio quando não há filmes.
- Nas telas abertas dentro das abas, arrastar a partir da borda esquerda volta para a tela anterior, com o mesmo efeito do botão de voltar: alterações não salvas são descartadas.
- Ao curtir um filme ou adicioná-lo à watchlist, o ícone do botão faz uma animação curta, que não ocorre com Reduzir Movimento ativo.
- Curtir, watchlist e avaliação só mudam na tela depois que o servidor confirma. Cada gravação faz uma única ida ao servidor, e o resultado é lido da cópia local do Firestore; o servidor só é consultado quando essa cópia não existe. A review aberta em Avaliar e a exigência de nota para curtir também usam essa cópia, atualizada ao abrir Movie Details, então uma mudança feita em outro aparelho com a tela já aberta só aparece ao reabri-la.
- Na avaliação, cada mudança de nota responde com uma vibração curta de seleção.
- O campo de busca mostra um botão para limpar o texto durante a edição. Tocar fora do campo, rolar os resultados ou abrir os filtros fecha o teclado.
- O app responde com vibração quando uma ação é concluída: leve ao curtir, alterar a watchlist ou remover de Listas, de sucesso ao salvar uma avaliação ou o perfil e de erro quando uma dessas ações falha. A vibração segue os ajustes do iOS e não ocorre em aparelhos sem suporte.
- Botões de ícone pequenos, como voltar, fechar, editar e lixeira, têm área de toque de até 44x44 pt, maior que o desenho visível.
- Quando não há reviews, o Perfil exibe um estado vazio na seção de reviews e “Minhas reviews” exibe um estado vazio próprio; no Perfil, “Ver tudo” fica oculto.
- O Perfil exibe o indicador de carregamento apenas na primeira carga da sessão. Nas visitas seguintes, mostra imediatamente o último perfil carregado e o atualiza em segundo plano; se essa atualização falhar, o conteúdo anterior é mantido. Esse cache fica em memória no repositório de usuário, associado ao UID: só é usado enquanto a mesma conta estiver logada, nunca é mostrado para outra conta, e excluir a conta o apaga. Ele não persiste entre aberturas do app.
- Listas e Minhas reviews seguem o mesmo comportamento de cache: o loading aparece só na primeira carga da sessão, as visitas seguintes mostram os últimos dados da conta logada e os atualizam em segundo plano, e uma falha nessa atualização mantém o conteúdo anterior. Em Listas, trocar de aba não faz nova busca.
- Sempre que a Home aparece, o estado “na watchlist” do filme em destaque é recarregado a partir das atividades da conta logada, sem loading e sem refazer as chamadas ao TMDB. Assim, mudanças feitas em Movie Details ou em Listas aparecem ao voltar para a Home, e depois de sair da conta ou trocar de conta o botão não mostra a watchlist da conta anterior.
- As Estatísticas consideram todos os filmes avaliados pelo usuário. Um filme pertence ao ano da sua avaliação (`ratedAt`).
- Chips horizontais abaixo do título permitem escolher o período: “Todo o período”/“All time” primeiro, seguido dos anos do mais recente para o mais antigo. Aparecem o ano atual (sempre, mesmo sem filmes) e os anos com pelo menos um filme avaliado. A tela abre no ano atual e mantém o período escolhido enquanto o app estiver aberto; ele volta ao ano atual ao entrar com outra conta ou na virada do ano.
- Com um ano selecionado, o cabeçalho mostra o ano e “Seu ano em filmes”/“Your Year in Film”; filmes, horas, reviews, gêneros, diretor e ator consideram só os filmes avaliados naquele ano, e a atividade mostra 12 barras por mês.
- Com “Todo o período”, o cabeçalho mostra “TODO O PERÍODO”/“ALL TIME” e “Sua vida em filmes”/“Your Life in Film”; os números somam todos os filmes, a contagem de reviews inclui todas as reviews de todos os tempos, e a seção vira “Atividade anual”, com uma barra por ano desde o primeiro ano com filmes até o ano atual (anos sem filmes aparecem zerados).
- Quando o carregamento falha, Estatísticas, Minhas reviews, Conta e Editar perfil mostram um aviso com “Tentar novamente”/“Try again”. Nas telas com botão de voltar, ele continua visível.
- Trocar de período não faz nova busca. As Estatísticas usam o mesmo comportamento de cache do Perfil: o loading aparece só na primeira carga da sessão, as visitas seguintes mostram o último histórico e o atualizam em segundo plano, e o cache nunca é mostrado para outra conta e é descartado na virada do ano.
- As alterações são salvas no Firestore durante o uso do app. Visitantes podem
  navegar pelo catálogo, mas precisam entrar ou criar uma conta para avaliar,
  favoritar, usar a watchlist ou remover itens das listas.
- Não há reset automático de dados no lançamento. O repositório Firestore usa
  o UID do Firebase como limite de isolamento dos dados.

### 5.5 Autenticação e conta

- O app abre em modo visitante; autenticação só é solicitada ao executar uma
  ação pessoal protegida.
- O fluxo atual usa Firebase Authentication com e-mail e senha, oferecendo
  cadastro com username, login e recuperação de senha. A cena e o coordinator mantêm
  contratos de provedores intercambiáveis, permitindo adicionar Google ou outro
  provedor futuramente sem alterar as cenas protegidas.
- A tela de recomendação exige uma conta autenticada antes de permitir a
  geração. Visitantes não recebem uma sessão Firebase anônima.
- O backend limita cinco chamadas de recomendação por UID autenticado por
  minuto.
- No cadastro, o documento `users/{uid}` e a reserva
  `usernames/{username}` são criados imediatamente após a conta do Firebase
  Authentication. Contas antigas sem perfil continuam sendo inicializadas sob
  demanda no primeiro acesso autenticado.
- Perfil, atividades, reviews e estatísticas são lidos do Firestore do usuário.
- O Perfil e a tela Conta permitem sair com confirmação; sair encerra apenas a
  sessão atual do Firebase e retorna o Perfil ao modo visitante, sem excluir
  dados da conta. A recuperação de senha é iniciada por e-mail na tela de
  autenticação.
- A sessão autenticada é local à instalação do app: um simulador e um device
  real precisam realizar login separadamente. Depois do login com a mesma conta,
  ambos acessam os mesmos dados persistidos pelo UID no Firebase.
- Erros de autenticação do Firebase são convertidos em mensagens amigáveis e
  localizadas para login, cadastro e recuperação de senha; erros de credencial
  não revelam se um e-mail está cadastrado. Essas mensagens são apresentadas em
  um alerta nativo do iOS.
- Excluir a conta exige digitar a senha. O Firebase confirma a senha antes de
  qualquer dado ser apagado: cancelar ou errar a senha não exclui nada. Se a
  exclusão falhar depois disso, parte dos dados pode já ter sido apagada, mas a
  conta continua existindo e a exclusão pode ser repetida.
- Os campos de senha da autenticação permitem alternar entre o texto oculto e
  visível por meio do botão de olho.
- Durante login, cadastro ou recuperação de senha, os controles são
  desabilitados e o botão principal exibe um indicador de carregamento até o
  Firebase responder.
- As regras em `storage.rules` permitem que cada usuário leia, crie e apague
  somente as próprias fotos, em JPEG de até 1 MB. A URL de download gravada no
  perfil contém um token: quem tiver a URL completa consegue abrir a foto. O
  Storage precisa estar ativado no projeto Firebase e as regras publicadas.
- As regras em `firestore.rules` permitem acesso somente ao próprio UID; o
  `firebase.json` também configura Auth e Firestore Emulator para testes locais.

---

## 6. Modelos de dados

### 6.1 Entidades de domínio (`Domain/Models/`)

**`Genre`**

```swift
struct Genre: Sendable, Hashable {
    let id: Int
    let name: String
}
```

**`Movie`**

```swift
struct Movie: Sendable {
    let id: Int
    let title: String
    let posterURL: URL?       // TMDB CDN w500
    let backdropURL: URL?     // TMDB CDN w780
    let releaseYear: String   // Primeiros 4 chars de releaseDate
    let rating: Double        // voteAverage
    let genres: [Genre]       // Resolvidos via genreLookup no mapping
    let runtime: Int?         // Presente no model; não populado pelos endpoints de lista
}
```

**`MovieDetails`** — agrega `Movie` + overview, cast, crew, watch providers e filmes similares. Tipos auxiliares: `MovieCastMember`, `MovieCrewMember`, `WatchProvider`.

**`User` e atividade de filmes**

- `User`: perfil, estatísticas, filme favorito, reviews e reviews recentes.
- `UserReview`: filme, nota, texto, data, ano de lançamento e diretor.
- `MovieActivity`: metadados do filme, nota, data da avaliação, favorito e watchlist.
- `MovieActivityMetadata`: dados necessários para criar ou atualizar a atividade local do filme.

**Regra de organização:** entidades de domínio ficam em `Domain/Models/`; Responses da API ficam em `Data/Models/`.

### 6.2 Responses da API

| Tipo | Campos principais |
|---|---|
| `MovieResponse` | `id`, `title`, `posterPath`, `backdropPath`, `releaseDate`, `voteAverage`, `genreIds`, `runtime` |
| `MovieListResponse` | `results: [MovieResponse]` |
| `GenreResponse` | `id`, `name` |
| `GenreListResponse` | `genres: [GenreResponse]` |

**Mapping:**

- `GenreResponse.toDomain()` → `Genre`
- `MovieResponse.toDomain(genreLookup:)` constrói URLs de imagem e resolve `genreIds` → `[Genre]`
- `MovieDetailsResponse.toDomain(...)` mapeia gêneros, cast, crew e providers

### 6.3 View Models (Presentation)

| Tipo | Uso |
|---|---|
| `FeaturedViewModel` | Seção hero (title, year, rating, genres, backdropURL) |
| `MovieCardViewModel` | Card horizontal (id, title, rating, posterURL, isTrending) |
| `GenreFilter` / `GenreFilterViewModel` | `[Genre]` no domínio/interactor; opções de chip (`[String]`) + índice selecionado na UI |
| `HomeModels.FetchContent.*` | Request/Response/ViewModel do fluxo VIP |
| `HomeModels.SelectGenre.Request` | Índice do chip selecionado |
| `ListsModels.FetchContent.*` | Snapshot filtrado por Watchlist, Curtidos ou Rated |
| `ListsModels.MovieCardViewModel` | Card de filme da cena Lists |

### 6.4 Persistência remota

Firebase Authentication identifica o usuário. O Firestore mantém:

| Caminho | Conteúdo |
|---|---|
| `users/{uid}` | Username, perfil, URL da foto (`avatarURL`), preferências de perfil e dados básicos da conta |
| `users/{uid}/activities/{movieId}` | Metadados do filme, nota, review, favorito e watchlist |
| `usernames/{username}` | Reserva única do username e UID proprietário |
| `movieRecommendationRateLimits/{sha256(uid)}` | Por janela de 24h, recomendações entregues (máx. 10) e tentativas (máx. 30) |

O Firebase Storage mantém a foto de perfil em
`users/{uid}/avatar/{uuid}.jpg`.

`FirestoreUserRepository`, `FirestoreMovieActivityRepository` e
`FirestoreStatsRepository` escondem o SDK atrás dos contratos de domínio. Não
há persistência pessoal local nem limpeza automática no lançamento.

Os documentos de rate limit são escritos somente pelo Admin SDK da Cloud
Function; o cliente não acessa esses documentos diretamente.

### 6.5 Cache interno do Interactor

```swift
private struct CachedHomeContent {
    let featured: Movie
    let nowPlaying: [Movie]
    let upcoming: [Movie]
    let trending: [Movie]
    let topRated: [Movie]
}
```

Armazena listas **antes** do filtro. `selectGenre()` reutiliza este cache sem rede.

---

## 7. API e integrações

### 7.1 TMDB API v3

| Config | Valor |
|---|---|
| Base URL | `https://api.themoviedb.org/3` |
| Autenticação | Bearer token v4 no header `Authorization` |
| Idioma | Query param `language` via `LocaleProvider.apiLanguage` |
| Token | `Keys.plist` → chave `API_KEY` (gitignored) |

### 7.2 Endpoints utilizados

| Endpoint | HTTP | Path | Uso |
|---|---|---|---|
| `MovieEndpoint.featured` | GET | `/movie/popular` | Hero (1º resultado) |
| `MovieEndpoint.nowPlaying` | GET | `/movie/now_playing` | Seção "Em cartaz" |
| `MovieEndpoint.upcoming` | GET | `/discover/movie` | Seção "Em breve" |
| `MovieEndpoint.releases` | GET | `/discover/movie` | Calendário da tela Estreias, um mês por vez |
| `MovieEndpoint.trending` | GET | `/trending/movie/week` | Seção "Em alta" |
| `MovieEndpoint.topRated` | GET | `/movie/top_rated` | Seção "Mais bem avaliados" |
| `MovieEndpoint.discover` | GET | `/discover/movie` | Busca filtrada (gênero, ano, nota mínima 0–10, idioma, texto) |
| `GenreEndpoint.movieList` | GET | `/genre/movie/list` | Chips de filtro + resolução de nomes |

### 7.3 CDN de imagens (fora do NetworkService)

| Asset | URL base |
|---|---|
| Posters | `https://image.tmdb.org/t/p/w500` + `posterPath` |
| Backdrops | `https://image.tmdb.org/t/p/w780` + `backdropPath` |

Carregadas via `UIImageView.loadImage(from:)` com a sessão de `ImageCache`.

### 7.4 Camada de rede

| Tipo | Responsabilidade |
|---|---|
| `NetworkServiceProtocol` | `request<T: Decodable>(_ builder:) async throws -> T` |
| `URLRequestBuilder` | Protocolo: path, method, query, headers, body |
| `NetworkConfiguration` | Base URL + headers padrão |
| `NetworkError` | Erros tipados (401, 403, 404, 5xx, decoding, underlying) |

### 7.5 Recomendação por IA

| Componente | Uso |
|---|---|
| `recommendMovie` | Callable Function regional `us-central1`; exige Firebase Auth; App Check está temporariamente sem enforcement em desenvolvimento |
| Gemini `gemini-3.5-flash-lite` | Sugere até 8 filmes com título, ano e explicação curta |
| TMDB `/search/movie` | Confirma cada sugestão por título (em inglês ou original) e ano (tolerância de 1 ano); as não encontradas, fora da época pedida ou citadas pelo usuário no texto (“tipo Um Contratempo”), são descartadas |
| TMDB `/movie/{id}` | Título e sinopse dos dois filmes do modo “Combinar filmes” |

O cliente envia `{ mode, prompt/movieIds, locale }`. Os únicos locales aceitos
no backend são `en-US` e `pt-BR`. A resposta contém somente `movieId` e
`explanation`; o cliente busca os detalhes canônicos do filme no TMDB antes de
exibir o resultado. As chaves TMDB e Gemini ficam em Firebase Secrets.

### 7.6 Contratos dos repositórios

```swift
protocol MovieRepositoryProtocol {
    func fetchNowPlaying(genres: [Genre]) async throws -> [Movie]
    func fetchUpcoming(genres: [Genre]) async throws -> [Movie]
    func fetchTheatricalReleases(from: Date, to: Date, genres: [Genre]) async throws -> [Movie]
    func fetchTrending(genres: [Genre]) async throws -> [Movie]
    func fetchTopRated(genres: [Genre]) async throws -> [Movie]
    func fetchFeatured(genres: [Genre]) async throws -> [Movie]
    func fetchMovieDetails(for movieId: Int) async throws -> MovieDetails
    func fetchTrailerKey(for movieId: Int) async throws -> String?
}

protocol GenreRepositoryProtocol {
    func genres() async throws -> [Genre]
    func invalidateCache() async
}

protocol MovieActivityRepositoryProtocol {
    func upsertMetadata(_ metadata: MovieActivityMetadata) async throws
    func fetchActivity(for movieId: Int) async throws -> MovieActivity?
    func fetchReview(for movieId: Int) async throws -> String?
    func rateMovie(for movieId: Int, rating: Double) async throws -> MovieActivity
    func unrateMovie(for movieId: Int) async throws -> MovieActivity
    func saveReview(for movieId: Int, rating: Double, text: String) async throws
    func setFavorite(_ isFavorite: Bool, for movieId: Int) async throws -> MovieActivity
    func setWatchlist(_ isInWatchlist: Bool, for movieId: Int) async throws -> MovieActivity
    func fetchActivities() async throws -> [MovieActivity]
}

protocol UserRepositoryProtocol {
    func fetchCurrentUser() async throws -> User
    func updateProfile(_ update: UserProfileUpdate) async throws -> User
    func updatePassword(_ update: UserPasswordUpdate) async throws
}
```

O `HomeInteractor` chama `genres()` uma vez e repassa `[Genre]` para cada `fetch*` do `MovieRepository`. O filtro por gênero usa `genre.id`, não o nome. O `MovieRepository` não depende de `GenreRepository`.

---

## 8. Fluxos principais

### 8.1 Carregamento inicial da Home

```
1. HomeViewController.viewDidLoad()
2. interactor.fetchContent(request:)
3. presenter.presentLoading() → skeleton
4. loadContent():
   a. genreRepository.genres() — uma request (ou cache hit)
   b. 5 async let em paralelo: fetchFeatured/NowPlaying/Upcoming/Trending/TopRated(genres:)
5. sortedGenres = gêneros ordenados por nome; chip "All/Todos" no índice 0
6. Salva CachedHomeContent
7. presentFilteredContent() → aplica filtro atual
8. presenter.presentContent() → HomeView exibe conteúdo
```

### 8.2 Atualização da Watchlist no destaque

```
1. Usuário toca Watchlist no FeaturedView
2. Delegate chain: FeaturedView → HomeContentView → HomeView → HomeViewController
3. HomeViewController → HomeInteractor.didTapWatchlist(movieId:isInWatchlist:)
4. HomeInteractor garante os metadados locais e chama MovieActivityRepository.setWatchlist()
5. HomePresenter mapeia o resultado
6. HomeView atualiza o ícone do botão; em erro, exibe alerta
```

### 8.3 Filtro por gênero (sem rede)

```
1. Usuário toca chip em ChipFilterView
2. Delegate chain: ChipFilterView → HomeContentView → HomeView → HomeViewController
3. interactor.selectGenre(index:)
4. Atualiza selectedGenreIndex
5. presentFilteredContent(from: cachedHomeContent)
6. presenter.presentContent() → UI atualiza instantaneamente
```

**Regras de filtro:**

- Índice 0 ("All"/"Todos"): sem filtro
- Demais índices: filmes cujo `Movie.genres` contém um `Genre` com o mesmo `id`

**Regras do featured ao filtrar:**

1. Sem gênero selecionado → featured original
2. Featured já tem o gênero → mantém
3. Senão → primeiro match em nowPlaying → trending → topRated
4. Nenhum match → oculta o featured para não exibir um filme fora do gênero

### 8.4 Pull-to-refresh

```
1. UIRefreshControl dispara refresh
2. genreRepository.invalidateCache() — limpa cache do actor
3. loadContent() — busca tudo de novo
4. selectedGenreIndex preservado; filtro reaplicado nos dados novos
```

### 8.5 Tratamento de erro

```
loadContent() catch → presenter.presentError(error)
    → HomeView.showError()
    → HomeErrorStateView com botão Retry
    → Retry chama fetchContent() novamente
```

### 8.6 Carregamento e navegação da Lists

```
1. ListsViewController.viewWillAppear()
2. ListsInteractor.fetchContent(): se MovieActivityRepository.cachedActivities()
   tiver dados da conta logada, exibe-os na hora; senão, exibe o loading
3. MovieActivityRepository.fetchActivities() (sempre, para revalidar)
4. ListsPresenter filtra o snapshot pela aba selecionada
5. ListsView exibe cards ou o empty state da aba
6. Toque no card → ListsRouter → MovieDetailsBuilding → Movie Details
7. Retorno à tab → mostra o último snapshot e faz novo fetch para refletir
   alterações feitas nos detalhes
8. Troca de aba → reapresenta o snapshot em cache, sem novo fetch
```

As abas usam as seguintes regras:

- Watchlist: `activity.isInWatchlist`
- Curtidos/Favorites: `activity.isFavorite`
- Rated: `activity.isRated`, ou seja, existe avaliação e data de avaliação

A remoção usa `setWatchlist(false)` ou `setFavorite(false)`. Para Rated,
`unrateMovie()` limpa a nota/data, remove o favorito dependente e exclui a
review associada; uma atividade que também está na watchlist permanece nela.

### 8.7 Carregamento e navegação do catálogo da Home

```
1. Usuário toca em “Ver tudo” em uma seção da Home
2. MovieSectionView envia a categoria tipada e o título localizado da seção
3. HomeRouter → MovieCatalogBuilding → MovieCatalogConfigurator
4. MovieCatalogInteractor carrega gêneros e a lista completa da categoria
5. MovieCatalogPresenter mapeia os filmes para cards da grade
6. MovieCatalogView exibe título, cards e loading inicial
7. Ao tocar em “Carregar mais”, MovieCatalogView exibe o loading no
   próprio botão e o MovieCatalogInteractor busca a próxima página
8. MovieCatalogView adiciona os cards sem remover os anteriores; em caso de
   erro, restaura o botão e exibe um alerta para permitir nova tentativa.
   Filmes repetidos pelo TMDB são descartados pelo identificador do filme
9. Tocar em um card abre Movie Details pelo MovieDetailsBuilding
```

As categorias usam `MovieCollectionCategory` (`nowPlaying`, `upcoming`, `trending` e
`topRated`) para selecionar o endpoint. Cada chamada informa o número da
página e o carregamento termina quando o TMDB informa que não existem mais
páginas. O texto exibido no cabeçalho é recebido da seção clicada e não é
usado para decidir qual endpoint chamar.

### 8.8 Avaliação e review de um filme

```
1. Usuário abre Movie Details e escolhe uma nota
2. O gate de autenticação abre a cena de login se necessário e retoma a ação
3. MovieDetailsInteractor chama MovieActivityRepository.rateMovie()
4. O repositório atualiza rating, ratedAt e updatedAt em
   `users/{uid}/activities/{movieId}`
5. Se houver texto, `saveReview()` cria ou atualiza o mesmo documento
6. Profile e Stats consultam as atividades e reviews para atualizar os agregados
```

### 8.9 Recomendação de filmes

```
1. Usuário abre a recomendação pelo botão flutuante da Home
2. Se não houver conta autenticada, o coordinator apresenta login/cadastro
3. No modo “Meu momento”, o texto descreve a preferência; no modo
   “Combinar filmes”, cada slot abre a Search, que fecha antes de devolver o
   filme escolhido; se ele já estiver no outro slot, a tela de recomendação
   exibe um alerta e mantém a seleção anterior
4. MovieRecommendationRepository chama `recommendMovie`
5. A Function valida que a conta não é anônima e aplica o limite diário; App Check
   está temporariamente sem enforcement em desenvolvimento e deve ser
   reativado antes da publicação
6. Gemini sugere títulos com explicação, o TMDB confirma quais existem e a
   Function sorteia um dos três mais adequados; os dois filmes escolhidos em “Combinar filmes”
   nunca são devolvidos. Sem sugestão confirmada, há uma segunda
   rodada; se ela também falhar, o app exibe o estado de erro
7. O iOS busca os detalhes completos do ID pelo MovieRepository
8. O Presenter formata o resultado; retry e nova recomendação retornam aos
   estados apropriados
9. Falhas do TMDB/Gemini exibem o estado de erro sem persistir resultado
10. Um toque fora do campo de texto dispensa o teclado, e sair da cena também
    fecha o teclado; tocar dentro do campo mantém o foco para edição
```

---

## 9. Estado e concorrência

### 9.1 Onde o estado vive

| Estado | Dono | Mecanismo |
|---|---|---|
| Cache de conteúdo da Home | `HomeInteractor` | `cachedHomeContent`, `sortedGenres`, `selectedGenreIndex` |
| Cache de gêneros da API | `GenreRepository` (actor) | `cache: [Genre]?` in-memory |
| Perfil e atividade de filmes | Firestore via repositórios por UID | `users/{uid}` e `users/{uid}/activities/{movieId}` |
| Estado visual (loading/content/error) | `HomeView` | `enum State { loading, content, error }` |
| Seleção de chip | `ChipFilterView` | `options` + `selectedIndex` via `configure` |
| Recomendação em andamento | `MovieRecommendationInteractor` | Task cancelável; resultado não é persistido |
| Limite diário da recomendação | Cloud Function | Transações Firestore por hash do UID |

### 9.2 Sem framework reativo

Fluxo unidirecional imperativo:

```
User → Delegate → ViewController → Interactor → Repository
    → Interactor → Presenter → ViewController.display*() → View
```

### 9.3 Concorrência Swift

- `async/await` em repositórios e interactor
- `GenreRepository` é `actor` — thread-safe para cache
- UI updates via `await MainActor.run { ... }` no interactor
- `Sendable` em protocolos, Responses da API e entidades de domínio (`Genre`, `Movie`, `MovieDetails`)

### 9.4 Por que filtrar no cliente?

- Resposta instantânea ao trocar gênero
- Menos chamadas de rede (endpoints de lista não suportam filtro por gênero)
- Todas as seções partem do mesmo snapshot do último refresh

---

## 10. Navegação

### 10.1 Estrutura atual

```
AppDelegate
  └── SceneDelegate
        └── UIWindow
              └── MainTabBarController
                    ├── SwipeBackNavigationController → Home (implementada)
                    ├── SwipeBackNavigationController → Search (implementada)
                    ├── SwipeBackNavigationController → Lists
                    ├── SwipeBackNavigationController → Stats (implementada)
                    └── SwipeBackNavigationController → Profile (implementada)
```

### 10.2 Home

- Navigation bar oculta (`setNavigationBarHidden(true)`)
- `HomeRouter` navega para Movie Details, MovieCatalog e abre trailer no YouTube
- `MovieCatalog` exibe a lista completa da seção escolhida em grade e permite
  voltar para a Home ou abrir Movie Details
- Sem deep linking, sem Coordinator pattern
- O ciclo de vida da interface usa `SceneDelegate`; o `AppDelegate` permanece
  responsável pela configuração do Firebase e pela composição das dependências

### 10.3 Cabeçalhos das telas secundárias

As telas secundárias abertas a partir do Profile mantêm o cabeçalho com título e
botão de voltar fixo, fora do conteúdo rolável. Isso se aplica a Account, Edit
Profile, Change Password, Language, Legal, Legal Document e My
Reviews. O conteúdo abaixo do cabeçalho rola independentemente.

Movie Details segue a mesma regra: o botão de voltar e o título compacto do
filme permanecem fixos, enquanto o hero com backdrop, poster e metadados rola
com as demais informações do filme. As telas raiz das tabs, como Home, Profile
e Stats, mantêm seus cabeçalhos de conteúdo roláveis e não fazem parte desse
padrão de navegação secundária.

### 10.4 Cadeia de delegates (eventos)

```
ChipFilterViewDelegate
    → HomeContentViewDelegate
        → HomeViewDelegate
            → HomeViewController
                → HomeInteractor

HomeErrorStateViewDelegate → (mesma cadeia)
UIRefreshControl → (mesma cadeia)
```

---

## 11. Localização

| Concern | Fonte |
|---|---|
| Labels, botões, títulos de aba | Device locale → `Strings` enum → `Localizable.strings` |
| Nomes de gênero nos filmes | `LocaleProvider.apiLanguage` → param `language` da API TMDB |

**Mapeamento de locale:**

| Device | API language |
|---|---|
| `pt*` | `pt-BR` |
| Outros | `en-US` |

Arquivos: `en.lproj/Localizable.strings`, `pt-BR.lproj/Localizable.strings`

---

## 12. UI e convenções

Documentadas em `view-conventions.md`:

- UI 100% programática — `required init?(coder:)` retorna `nil`; subclasses de `UIStackView` usam o inicializador não-falível herdado e chamam `setup()` sem `fatalError()`
- `// MARK: -` em ordem fixa por arquivo
- `private lazy var` para componentes de UI
- Cartography: um `constrain<Component>()` por subview
- Cells em arquivos separados com `static let reuseId`
- Views expõem `configure(viewModel:)` — sem lógica de negócio na UI

### Paleta

O app usa somente o tema escuro, definido por `UIUserInterfaceStyle = Dark` no `Info.plist`, independentemente do tema do iOS. Não há opção de aparência no Perfil, e uma preferência de tema salva por versões anteriores é ignorada. As cores do asset catalog têm uma única variante.

| Cor (Asset) | Uso |
|---|---|
| `AppBackground` | Fundo geral (~#101010) |
| `CardBackground` | Cards e seções |
| `AccentYellow` | Destaques, botões principais, tab selecionada |
| `TextSecondary` | Texto secundário, ícones inativos |
| `DestructiveRed` | Ações e estados destrutivos |
| `GenrePink` / `GenreCyan` | Tons semânticos das barras de gêneros nas estatísticas |

### Image loader

`UIImageView+AsyncLoad` e `ImageCache`:
- O download anterior é cancelado quando a view recebe outra imagem
- Imagens já decodificadas ficam na memória (limite de 100 MB)
- Arquivos baixados ficam em disco (limite de 200 MB), respeitando a validade enviada pelo servidor; o iOS pode apagá-los quando falta espaço

---

## 13. Build e setup

### Pré-requisitos

1. Xcode 15+
2. Criar `cineteca/Keys.plist`:
   ```xml
   <?xml version="1.0" encoding="UTF-8"?>
   <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
   <plist version="1.0">
   <dict>
       <key>API_KEY</key>
       <string>SEU_TOKEN_TMDB_V4</string>
   </dict>
   </plist>
   ```
3. Abrir `cineteca.xcodeproj`
4. Build & Run em simulador iOS 17+

### Dependências SPM

Cartography e Firebase iOS SDK são resolvidos automaticamente pelo Xcode. O
`Package.resolved` (`cineteca.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/`)
é versionado de propósito: fixa as versões de cada pacote para que toda máquina
e CI compile as mesmas builds, em vez de resolver versões livres a cada clone.

Sem esse arquivo, um resolve livre escolhia versões diferentes das validadas
(ex.: `firebase-ios-sdk` 13.3.0 em vez de 13.2.0).

O primeiro build baixa cerca de 14 pacotes do Firebase e demora mais que os
seguintes. Se a resolução falhar com `Missing package product` ou
`fatal: unable to read tree`, o cache local do SwiftPM está corrompido:
remova `~/Library/Caches/org.swift.swiftpm/repositories` e
`~/Library/Developer/Xcode/DerivedData/cineteca-*`, e deixe o Xcode resolver de novo.

### Configurações de build

| Setting | Valor |
|---|---|
| Target | `cineteca` (app único) |
| iOS Deployment Target | 17.0 |
| Devices | iPhone + iPad |
| Orientação | Portrait only |
| Code signing | Automatic |
| Info.plist | Manual (`GENERATE_INFOPLIST_FILE = NO`) |

### Não presente no repo

- Fastlane
- CI/CD (GitHub Actions, GitLab CI)
- TestFlight / App Store config
- Target de testes (unit/UI)

---

## 14. Gaps e pontos de discussão

Sugestões de tópicos para a conversa com o engenheiro iOS:

| # | Tópico | Contexto |
|---|---|---|
| 1 | **Próximas features** | Push por servidor, com aviso de chegada ao streaming |
| 2 | **UseCase vs Interactor** | Regra de filtro no Interactor é suficiente? Quando extrair? |
| 3 | **Modularização** | Monolito hoje; `architecture.md` descreve split Interface/Implementation |
| 4 | **Testes** | Criar um target de testes unitários; o projeto ainda não tem testes automatizados |
| 5 | **Image loading** | Loader próprio com cache em memória e disco; avaliar Nuke/Kingfisher só se faltar recurso |
| 6 | **Persistência** | Validar regras, índices e comportamento offline do Firestore Emulator e do projeto Firebase |
| 7 | **iOS 17 baseline** | Permite concurrency moderna sem preocupação com retrocompat |
| 8 | **Delegates vs closures** | Cadeia de 4 delegates na Home — alternativas? |
| 9 | **VIP boilerplate** | Vale a pena para cenas simples? Quando usar MVVM-C? |
| 10 | **Acessibilidade** | Sem labels/hints explícitos nas views customizadas |

### Seams naturais para testes

| Camada | O que testar |
|---|---|
| `HomeInteractor` | Filtro por gênero, resolução do featured, reuso de cache |
| `HomePresenter` | Formatação de rating, mapeamento para ViewModels |
| `MovieRepository` | Response → domain com mock de `NetworkService` |
| `GenreRepository` | Cache hit, `invalidateCache` |
| `NetworkService` | Mapeamento de status codes, erros de decoding |
| `LocaleProvider` | `pt` → `pt-BR`, fallback → `en-US` |

---

## 15. Diagramas UML — Use Cases

### 15.1 Visão geral do sistema

```mermaid
graph TB
    subgraph Sistema["Sistema Cineteca"]
        UC1((Visualizar Home))
        UC2((Atualizar conteúdo))
        UC3((Filtrar por gênero))
        UC4((Ver filme em destaque))
        UC5((Navegar entre abas))
        UC6((Tratar erro de rede))
    end

    Usuario((Usuário))
    TMDB((TMDB API))

    Usuario --> UC1
    Usuario --> UC2
    Usuario --> UC3
    Usuario --> UC4
    Usuario --> UC5
    Usuario --> UC6

    UC1 -.->|include| UC4
    UC1 -.->|include| UC3
    UC2 -.->|extend| UC1
    UC6 -.->|extend| UC1

    UC1 --> TMDB
    UC2 --> TMDB
```

### 15.2 Use Cases — Aba Home (implementados)

```mermaid
graph LR
    subgraph Atores
        U((Usuário))
        API((TMDB API))
    end

    subgraph "Cineteca — Home"
        direction TB

        UC_LOAD[Carregar feed da Home]
        UC_SKELETON[Exibir skeleton loading]
        UC_FEATURED[Exibir filme em destaque]
        UC_SECTIONS[Exibir seções de filmes]
        UC_GENRES[Exibir filtro de gêneros]
        UC_FILTER[Filtrar filmes por gênero]
        UC_REFRESH[Atualizar via pull-to-refresh]
        UC_ERROR[Exibir erro e permitir retry]
        UC_IMAGES[Carregar imagens do CDN]
    end

    U --> UC_LOAD
    U --> UC_FILTER
    U --> UC_REFRESH
    U --> UC_ERROR

    UC_LOAD --> UC_SKELETON
    UC_LOAD --> API
    UC_LOAD --> UC_FEATURED
    UC_LOAD --> UC_SECTIONS
    UC_LOAD --> UC_GENRES
    UC_LOAD --> UC_IMAGES

    UC_FILTER --> UC_FEATURED
    UC_FILTER --> UC_SECTIONS

    UC_REFRESH --> UC_LOAD
    UC_ERROR --> UC_LOAD

    API --> UC_IMAGES
```

### 15.3 Use Cases — Planejados (não implementados)

```mermaid
graph TB
    subgraph Atores
        U((Usuário))
        API((TMDB API))
    end

    subgraph "Cineteca — Roadmap"
        UC_NOTIFY[Receber push do servidor]
        UC_SEEALL[Ver lista completa]
    end

    U -.->|futuro| UC_NOTIFY
    U -.->|futuro| UC_SEEALL

    style UC_NOTIFY fill:#333,stroke:#666,stroke-dasharray: 5 5
    style UC_SEEALL fill:#333,stroke:#666,stroke-dasharray: 5 5
```

### 15.4 Diagrama de casos de uso — Filtro por gênero (detalhe)

```mermaid
sequenceDiagram
    actor Usuário
    participant ChipFilterView
    participant HomeViewController
    participant HomeInteractor
    participant HomePresenter
    participant HomeView

    Usuário->>ChipFilterView: Toca chip de gênero
    ChipFilterView->>HomeViewController: didSelectOption(at:) → didSelectGenre(at:)
    HomeViewController->>HomeInteractor: selectGenre(index)

    alt índice inválido ou igual ao atual
        HomeInteractor-->>HomeViewController: return (no-op)
    else índice válido
        HomeInteractor->>HomeInteractor: selectedGenreIndex = index
        HomeInteractor->>HomeInteractor: presentFilteredContent(cachedHomeContent)
        Note over HomeInteractor: Filtra nowPlaying, upcoming, trending, topRated<br/>Resolve featured conforme regras
        HomeInteractor->>HomePresenter: presentContent(response)
        HomePresenter->>HomePresenter: map Movie → ViewModel
        HomePresenter->>HomeViewController: displayContent(viewModel)
        HomeViewController->>HomeView: configure(viewModel)
        HomeView-->>Usuário: UI atualizada instantaneamente
    end
```

### 15.5 Diagrama de casos de uso — Carregamento inicial

```mermaid
sequenceDiagram
    actor Usuário
    participant HomeVC as HomeViewController
    participant Interactor as HomeInteractor
    participant Presenter as HomePresenter
    participant MovieRepo as MovieRepository
    participant GenreRepo as GenreRepository
    participant API as TMDB API
    participant View as HomeView

    Usuário->>HomeVC: Abre aba Home
    HomeVC->>Interactor: fetchContent()
    Interactor->>Presenter: presentLoading()
    Presenter->>HomeVC: displayLoading()
    HomeVC->>View: showSkeleton()

    Interactor->>GenreRepo: genres()
    GenreRepo->>API: GET /genre/movie/list
    API-->>GenreRepo: GenreListResponse
    GenreRepo-->>Interactor: [Genre]

    par Requisições de filmes em paralelo
        Interactor->>MovieRepo: fetchFeatured(genres:)
        Interactor->>MovieRepo: fetchNowPlaying(genres:)
        Interactor->>MovieRepo: fetchUpcoming(genres:)
        Interactor->>MovieRepo: fetchTrending(genres:)
        Interactor->>MovieRepo: fetchTopRated(genres:)
    end

    MovieRepo->>API: GET /movie/popular, /now_playing, etc.
    API-->>MovieRepo: MovieListResponse

    MovieRepo-->>Interactor: [Movie]

    Interactor->>Interactor: sortedGenres + cache
    Interactor->>Interactor: presentFilteredContent()
    Interactor->>Presenter: presentContent(response)
    Presenter->>HomeVC: displayContent(viewModel)
    HomeVC->>View: configure(viewModel)
    View-->>Usuário: Feed completo exibido
```

---

## 16. Diagramas UML — Arquitetura

### 16.1 Diagrama de componentes

```mermaid
graph TB
    subgraph Presentation
        VC[HomeViewController]
        V[HomeView + Subviews]
        I[HomeInteractor]
        P[HomePresenter]
        R[HomeRouter - stub]
        C[HomeConfigurator]
    end

    subgraph Domain
        ENT[Entities: Genre, Movie, MovieDetails]
        MRP[MovieRepositoryProtocol]
        GRP[GenreRepositoryProtocol]
    end

    subgraph Data
        MR[MovieRepository]
        GR[GenreRepository actor]
        NS[NetworkService]
        EP[Endpoints]
        RES[API Responses]
    end

    subgraph Application
        AD[AppDependencies]
        LP[LocaleProvider]
    end

    subgraph External
        TMDB[(TMDB API)]
        CDN[(TMDB CDN)]
    end

    C --> VC & I & P & R & V
    VC --> I
    I --> P
    P --> VC
    VC --> V
    I --> MRP & GRP
    MR -.-> MRP
    GR -.-> GRP
    MR & GR --> NS
    NS --> EP
    MR --> RES
    AD --> MR & GR & LP
    NS --> TMDB
    V --> CDN
```

### 16.2 Diagrama de classes — VIP Home (simplificado)

```mermaid
classDiagram
    class HomeViewController {
        -interactor: HomeBusinessLogic
        -router: HomeRoutingLogic
        -customView: HomeView
        +fetchContent()
        +displayContent(viewModel)
        +displayLoading()
        +displayError()
    }

    class HomeInteractor {
        -presenter: HomePresentationLogic
        -repository: MovieRepositoryProtocol
        -genreRepository: GenreRepositoryProtocol
        -cachedHomeContent: CachedHomeContent?
        -sortedGenres: [Genre]
        -selectedGenreIndex: Int
        +fetchContent()
        +refresh()
        +selectGenre()
    }

    class HomePresenter {
        -view: HomeDisplayLogic?
        +presentContent()
        +presentLoading()
        +presentError()
    }

    class HomeRouter {
        -viewController: UIViewController?
    }

    class MovieRepository {
        -networkService: NetworkServiceProtocol
        -localeProvider: LocaleProviderProtocol
        +fetchFeatured(genres:)
        +fetchNowPlaying(genres:)
        +fetchUpcoming(genres:)
        +fetchTrending(genres:)
        +fetchTopRated(genres:)
        +fetchMovieDetails(for:)
        +fetchTrailerKey(for:)
    }

    class GenreRepository {
        -cache: [Genre]?
        +genres()
        +invalidateCache()
    }

    HomeViewController --> HomeInteractor : usa
    HomeViewController --> HomeRouter : usa
    HomeInteractor --> HomePresenter : usa
    HomeInteractor --> MovieRepository : usa
    HomeInteractor --> GenreRepository : usa
    HomePresenter --> HomeViewController : atualiza
```

### 16.3 Diagrama de pacotes / módulos (estado atual vs futuro)

```mermaid
graph LR
    subgraph "Hoje — Monolito"
        APP[App Target]
        APP --- PRES[Presentation]
        APP --- DOM[Domain]
        APP --- DATA[Data]
        APP --- APPL[Application]
    end

    subgraph "Futuro — Modularizado"
        direction TB
        IF_HOME[HomeInterface]
        IMPL_HOME[HomeImplementation]
        IF_DATA[DataInterface]
        IMPL_DATA[DataImplementation]
        IF_NET[NetworkInterface]
        IMPL_NET[NetworkImplementation]

        IMPL_HOME --> IF_DATA
        IMPL_HOME --> IF_HOME
        IMPL_DATA --> IF_NET
        IMPL_DATA --> IF_DATA
    end

    APP -.->|evolução| IF_HOME
```

---

## Referências rápidas

| Documento | Conteúdo |
|---|---|
| [README.md](README.md) | Setup, Home, filtro por gênero |
| [architecture.md](architecture.md) | Baseline iFood, VIP/MVVM, quando usar UseCase/DataSource |
| [view-conventions.md](view-conventions.md) | Padrões de UI, Cartography, delegates |

---

*Gerado para apoio à discussão técnica. Para contribuir, leia os três documentos acima antes de alterar código de UI ou arquitetura.*

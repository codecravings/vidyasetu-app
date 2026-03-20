# VidyaSetu

**Learn like a story, remembered forever.**

VidyaSetu is an AI-powered learning app that transforms any topic into interactive visual novel-style lessons with persistent AI memory. The app remembers what you've studied, where you struggled, and adapts every lesson to your learning journey.

## Features

- **Story-Based Learning** — Any topic turned into an engaging visual novel with characters, dialogue, and scenes
- **Persistent AI Memory (Hindsight)** — The app remembers your entire learning history across sessions. Every quiz result, every mistake, every topic is stored and used to personalize future lessons
- **Adaptive Difficulty** — AI assesses your knowledge level (Basics/Intermediate/Advanced) based on past performance
- **AI Study Companion** — Chat with an AI that knows your full learning history and gives personalized study advice
- **Movie/TV Learning Style** — Learn through your favorite franchise characters (e.g., learn Physics through Breaking Bad)
- **AI Character Portraits** — Character images generated in real-time using OpenAI DALL-E 3
- **Smart Topic Tracking** — Track studied topics with accuracy, stars, levels, and streaks
- **Quiz System** — 3 questions per lesson with star ratings and XP rewards
- **Battle Mode** — Real-time competitive learning battles with matchmaking
- **Achievements & Leaderboards** — Gamified progression system

## Tech Stack

- **Frontend:** Flutter (Dart)
- **Backend:** Firebase (Auth, Firestore, Storage, Cloud Functions)
- **AI Story Generation:** DeepSeek API
- **AI Memory:** Hindsight by Vectorize (Retain/Recall/Reflect)
- **Image Generation:** OpenAI (DALL-E 3)
- **Architecture:** Feature-first modular, Go Router navigation

## Project Structure

```
vidyasetu/
├── lib/
│   ├── main.dart                          # App entry point, Firebase init
│   ├── firebase_options.dart              # Firebase config
│   ├── routes/
│   │   └── app_router.dart                # Go Router — all route definitions
│   ├── core/
│   │   ├── constants/
│   │   │   ├── app_constants.dart         # XP rewards, league tiers, difficulty multipliers
│   │   │   └── asset_paths.dart           # Asset path constants
│   │   ├── services/
│   │   │   ├── firebase_service.dart      # Firebase singleton (Firestore, Auth, Storage)
│   │   │   ├── hindsight_service.dart     # Hindsight Memory API (Retain/Recall/Reflect)
│   │   │   └── openai_image_service.dart  # OpenAI DALL-E 3 character portrait generation
│   │   ├── theme/
│   │   │   ├── app_theme.dart             # Dark neon/glassmorphism theme (Orbitron + Space Grotesk)
│   │   │   └── glass_morphism.dart        # Glassmorphism decoration utilities
│   │   ├── utils/
│   │   │   ├── validators.dart            # Form validation helpers
│   │   │   └── xp_calculator.dart         # XP calculation with difficulty/streak multipliers
│   │   └── widgets/
│   │       ├── animated_counter.dart      # Animated number counter widget
│   │       ├── glass_container.dart       # Reusable glass container widget
│   │       ├── neon_button.dart           # Neon-styled button widget
│   │       ├── neon_text_field.dart        # Neon-styled text field widget
│   │       └── particle_background.dart   # Animated particle background
│   ├── features/
│   │   ├── auth/
│   │   │   ├── screens/
│   │   │   │   ├── splash_screen.dart     # App splash with animations
│   │   │   │   ├── login_screen.dart      # Email + Google Sign-In
│   │   │   │   ├── register_screen.dart   # Registration with interests
│   │   │   │   └── home_screen.dart       # Main dashboard (hero card, topics, streak, AI recs)
│   │   │   └── services/
│   │   │       └── auth_service.dart      # Auth + Firestore user creation
│   │   ├── story_learning/               # Core learning engine
│   │   │   ├── screens/
│   │   │   │   ├── story_screen.dart      # 6-phase flow: Level → Style → Load → Story → Quiz → Results
│   │   │   │   └── your_topics_screen.dart # Dedicated topics page with AI insights
│   │   │   ├── services/
│   │   │   │   ├── deepseek_service.dart  # DeepSeek API client with auto-continuation
│   │   │   │   └── story_generator_service.dart # Prompt builder + Hindsight context injection
│   │   │   ├── models/
│   │   │   │   ├── story_response.dart    # Parsed story JSON model
│   │   │   │   ├── story_scene.dart       # Scene model (dialogue, narration, emotion)
│   │   │   │   ├── story_character.dart   # Character model (name, role, color)
│   │   │   │   └── story_style.dart       # Learning style enum (Practical, Movie/TV)
│   │   │   ├── widgets/
│   │   │   │   ├── style_selector.dart    # Learning style picker cards
│   │   │   │   ├── character_portrait.dart # Character avatar widget
│   │   │   │   ├── speech_bubble.dart     # Dialogue bubble with typewriter animation
│   │   │   │   └── story_progress_bar.dart # Scene progress indicator
│   │   │   └── data/
│   │   │       └── characters.dart        # Default character data
│   │   ├── companion/
│   │   │   └── screens/
│   │   │       └── study_companion_screen.dart # AI study assistant (Hindsight-powered)
│   │   ├── profile/
│   │   │   ├── screens/
│   │   │   │   └── profile_screen.dart    # Profile with Overview + Achievements tabs
│   │   │   └── widgets/
│   │   │       ├── league_badge.dart      # League tier badge
│   │   │       ├── skill_radar_chart.dart # Skill visualization
│   │   │       └── xp_progress_bar.dart   # XP progress bar
│   │   ├── battle/
│   │   │   ├── screens/
│   │   │   │   ├── battle_matchmaking_screen.dart # Matchmaking with animation
│   │   │   │   ├── battle_screen.dart     # Real-time battle gameplay
│   │   │   │   ├── battle_result_screen.dart # Post-battle results + XP
│   │   │   │   └── battle_lobby_screen.dart # Battle mode selection
│   │   │   ├── services/
│   │   │   │   └── battle_service.dart    # Firestore battle management
│   │   │   ├── models/
│   │   │   │   └── battle_model.dart      # Battle data model
│   │   │   └── widgets/
│   │   │       ├── battle_timer_widget.dart # Countdown timer
│   │   │       └── opponent_card.dart     # Opponent info card
│   │   ├── achievements/
│   │   │   ├── screens/
│   │   │   │   └── achievements_screen.dart # Achievement grid with unlock state
│   │   │   └── widgets/
│   │   │       └── achievement_card.dart  # Achievement card with detail popup
│   │   ├── challenges/
│   │   │   ├── screens/
│   │   │   │   ├── challenge_list_screen.dart
│   │   │   │   ├── challenge_detail_screen.dart
│   │   │   │   └── create_challenge_screen.dart
│   │   │   ├── services/
│   │   │   │   ├── ai_challenge_service.dart # Gemini-powered challenge generation
│   │   │   │   └── challenge_service.dart
│   │   │   ├── models/
│   │   │   │   └── challenge_model.dart
│   │   │   └── widgets/
│   │   │       └── challenge_card.dart
│   │   ├── courses/
│   │   │   ├── data/
│   │   │   │   └── course_data.dart       # Static course catalogue (Physics, Math)
│   │   │   └── screens/
│   │   │       ├── courses_screen.dart    # Course listing
│   │   │       ├── lesson_screen.dart     # Course lesson viewer
│   │   │       ├── physics_game_screen.dart
│   │   │       ├── math_game_screen.dart
│   │   │       └── dsa_game_screen.dart
│   │   ├── chat/
│   │   │   └── screens/
│   │   │       └── chat_screen.dart       # Real-time chat (list + detail)
│   │   ├── leaderboard/
│   │   │   ├── screens/
│   │   │   │   └── leaderboard_screen.dart
│   │   │   └── widgets/
│   │   │       └── podium_widget.dart     # Top 3 podium display
│   │   ├── learning_paths/
│   │   │   ├── screens/
│   │   │   │   └── learning_paths_screen.dart
│   │   │   └── widgets/
│   │   │       └── path_node.dart
│   │   ├── onboarding/
│   │   │   └── screens/
│   │   │       └── onboarding_screen.dart # Interest selection + welcome
│   │   ├── search/
│   │   │   ├── screens/
│   │   │   │   └── search_screen.dart
│   │   │   ├── services/
│   │   │   │   └── search_service.dart
│   │   │   └── models/
│   │   │       └── search_results.dart
│   │   ├── spectator/
│   │   │   └── screens/
│   │   │       └── spectator_screen.dart  # Watch live battles
│   │   └── forum/
│   │       ├── screens/
│   │       │   ├── forum_screen.dart
│   │       │   └── forum_post_screen.dart
│   │       ├── services/
│   │       │   └── forum_service.dart
│   │       ├── models/
│   │       │   └── forum_post_model.dart
│   │       └── widgets/
│   │           └── forum_post_card.dart
│   └── models/                            # Shared data models
│       ├── user_model.dart
│       ├── battle_model.dart
│       ├── challenge_model.dart
│       ├── forum_post_model.dart
│       ├── learning_path_model.dart
│       └── achievement_model.dart
├── functions/                             # Firebase Cloud Functions (Node 18 / TypeScript)
│   ├── src/
│   │   └── index.ts                       # Battle logic, matchmaking, leaderboards, API proxies
│   └── package.json
├── assets/
│   ├── images/                            # App images and banners
│   ├── animations/                        # Lottie/animation files
│   ├── icons/                             # Custom icons
│   └── fonts/                             # Custom fonts
├── docs/
│   ├── ARCHITECTURE.md                    # System architecture documentation
│   ├── DATABASE_SCHEMA.md                 # Firestore schema for all collections
│   └── API_PROMPTS.md                     # AI prompt templates
├── firebase.json                          # Firebase config (Hosting, Firestore, Functions)
├── firestore.rules                        # Firestore security rules
├── storage.rules                          # Firebase Storage security rules
├── pubspec.yaml                           # Flutter dependencies
└── analysis_options.yaml                  # Dart analyzer config
```

## Architecture

### AI Memory Flow (Hindsight)
```
Student completes lesson
    → Retain: quiz score, mistakes, concepts stored in memory bank
    → Next lesson on same topic:
        → Recall: fetch past learning history
        → Inject into DeepSeek prompt → personalized lesson
    → Study Companion:
        → Reflect: AI reasons over all memories → insights & advice
    → Level Assessment:
        → Structured Reflect: returns recommended level + reasoning
```

### Story Learning 6-Phase Flow
```
LEVEL_SELECT → STYLE_SELECT → LOADING → STORY → QUIZ → RESULTS
     │              │             │         │        │        │
  AI picks      Practical    DeepSeek   Visual   3 MCQs   Stars,
  difficulty    or Movie/TV  generates  novel    scored    XP, save
  from memory   style pick   story+quiz display           to memory
```

### Data Persistence
```
Quiz completed → Save to SharedPreferences (instant, offline)
              → Save to Firestore (background sync)
              → Retain to Hindsight Memory (AI context)
```

## Setup

1. Clone the repo
2. Add your API keys in:
   - `lib/core/services/hindsight_service.dart` — Hindsight API key
   - `lib/features/story_learning/services/deepseek_service.dart` — DeepSeek API key
   - `lib/core/services/openai_image_service.dart` — OpenAI API key
3. Run:
   ```bash
   flutter pub get
   flutter run
   ```

## Cloud Functions Setup
```bash
cd functions
npm install
npm run build
firebase deploy --only functions
```

## Live Demo

**Web:** [vidyasetu-app.web.app](https://vidyasetu-app.web.app)

## Built By

**Omkar Gholwe** & **Aryan Wanve**

Built for Recursion 7.0 Hackathon 2026

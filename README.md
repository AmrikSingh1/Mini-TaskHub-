# 📋 Mini TaskHub

A premium, production-ready Personal Task Management application built with **Flutter** and **Supabase**. Featuring a high-end dark theme (and light mode) inspired by the DayTask design system, implementing a robust architecture with **Provider** for state management and **Realtime** capabilities for messaging.

---

## 🚀 Key Features

### 🏢 Task Management
- **Dashboard Overview**: Categorization of "Ongoing" and "Completed" tasks with progress tracking.
- **Detailed Checklists**: Tasks contain "Work Items" (Sub-tasks) that can be toggled, renamed, or deleted.
- **Auto-Sync Completion**: Tasks automatically move to "Completed" status when 100% of work items are checked off.
- **Team Collaboration**: Add/remove members to tasks with real-time user search.
- **Full Meta Editing**: Modify titles, descriptions, due dates, and times with a dedicated "Edit Mode" and "Save" flow.
- **Advanced Filtering**: Search by title and sort by "Newest First" or "Oldest First".

### 💬 Real-Time Messaging
- **P2P Chat**: Telegram-style instant messaging powered by Supabase Realtime.
- **Presence**: Real-time "Online" and "Last Seen" status tracking for all users.
- **Image Sharing**: Send images from gallery with a staged preview and optional text captions.
- **Auto-Routing**: Clicking on notification or user cards jumps directly into the specific chat.

### 👤 Profile & User Experience
- **Premium Branding**: Custom "Mini TaskHub" boot splash screen and dual-tone branding (Mini in White, TaskHub in Yellow).
- **Dynamic Theming**: One-tap toggle between "Dark Mode" (Default) and "Light Mode".
- **Edit Mode**: Lock/Unlock profile fields with a pencil icon to prevent accidental edits.
- **Avatar Management**: Upload and change profile photos directly to Supabase Storage.
- **UX Polish**: 
  - Global keyboard dismissal on tap-outside.
  - Confirmation dialogs for destructive actions (Delete Task, Logout).
  - Smooth page transitions and screen utility (`Flutter_ScreenUtil`) for multi-device support.

---

## 📂 Folder Structure

```
lib/
├── main.dart                    # Entry point, Global providers, Keyboard dismissal logic
├── app/
│   ├── constants.dart           # Supabase keys, Table constants
│   └── theme.dart               # Design system (Colors, AppTextStyles, PilatExtended Font)
├── models/
│   ├── task_model.dart          # Task entity with completion & progress logic
│   ├── task_work_model.dart     # Sub-task / Checklist item model
│   ├── message_model.dart       # Chat message entity
│   ├── profile_model.dart       # User profile details
│   └── chat_room_model.dart     # Messaging group/room model
├── services/
│   └── supabase_service.dart    # Singleton service for Auth, DB, Realtime, and Storage
├── providers/
│   ├── auth_provider.dart       # User session state & metadata updates
│   ├── task_provider.dart       # Global task list, sorting, and filtering state
│   └── message_provider.dart    # Chat message streams & typing indicators
├── screens/
│   ├── boot_splash_screen.dart   # Initial branding splash & auto-routing
│   ├── splash_screen.dart       # Onboarding landing page
│   ├── main_shell.dart          # Persistent Bottom Nav scaffold
│   ├── task_detail_screen.dart  # Interactive task view with Edit/Save logic
│   ├── chat_screen.dart         # Messaging interface with image staging
│   └── profile_screen.dart      # User stats & settings (Pencil edit mode)
├── widgets/                     # Reusable UI components (TaskTile, AppButton, etc.)
└── utils/                       # Date formatters (IST logic), Validators
```

---

## 🔧 Database Setup (Supabase)

The application requires the following schema to function correctly:

### Tables
| Table | Key Features |
|-------|--------------|
| `profiles` | `id` (UUID), `full_name`, `username` (unique), `avatar_url`, `last_seen` |
| `tasks` | `id`, `user_id`, `title`, `description`, `status`, `due_date`, `time_of_day` |
| `task_works` | `id`, `task_id` (FK), `title`, `is_done` (Boolean) |
| `task_members` | `task_id` (FK), `user_id` (FK) |
| `chat_rooms` | `id`, `created_at` |
| `room_members` | `room_id`, `user_id` |
| `messages` | `id`, `room_id`, `sender_id`, `content`, `image_url` |

### Trigger for Auto-Profiles
```sql
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
  INSERT INTO public.profiles (id, full_name, username)
  VALUES (new.id, new.raw_user_meta_data->>'full_name', SPLIT_PART(new.email, '@', 1));
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE PROCEDURE public.handle_new_user();
```

---

## 🎨 Design Tokens

- **Font**: `Pilat Extended` (DemiBold) for headings, `Inter` for body.
- **Primary Color**: `#FED36A` (Amber Yellow)
- **Background**: `#212832` (Dark Charcoal)
- **Surfaces**: `#455A64` / `#263238`

---

## 🧪 Tech Stack

- **Framework**: Flutter (Dart)
- **Backend**: Supabase (PostgreSQL, Auth, Storage, Edge Functions, Realtime)
- **State Management**: Provider
- **Responsiveness**: Flutter ScreenUtil
- **Preferences**: Shared Preferences (for onboarding state)
- **Media**: Image Picker + Supabase Storage

---

## 📝 License
Proprietary. Developed for personal task management excellence.

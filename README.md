# Todo

A Flutter todo list application that fetches tasks from a REST API with paginated lazy loading.

## Features

- Fetches todos from `https://apimocker.com/todos` with pagination (10 items per page)
- Lazy loading — automatically loads the next page when scrolling near the bottom
- Pull-to-refresh to reload the list
- Add new todos locally with title and description validation
- Toggle todos as completed/uncompleted locally
- Client-side search to filter tasks by title or description
- Manual JSON serialization (no code generation)
- Uses only the `http` package as an external dependency

## How to Run

```bash
flutter pub get
flutter run
```

# Question Navigator

A floating macOS sidebar for Codex desktop conversations. Double-click a question to scroll to the matching message and briefly highlight it.

## Build and run

On macOS with Xcode Command Line Tools installed, run these commands from the repository root.

```sh
./build.sh
open "$HOME/Applications/QuestionNavigator.app"
```

The build replaces any existing QuestionNavigator app at that path. In System Settings → Privacy & Security → Accessibility, add QuestionNavigator. After rebuilding, you may need to remove the previous entry and add the new app again because the build uses ad hoc signing.

Open a conversation in Codex and select the same chat from the sidebar menu. The list refreshes every three seconds. Double-click a row to jump within the open conversation.

## Privacy and limitations

The app reads the local Codex session index and conversation logs under `~/.codex` and uses macOS Accessibility to locate chat bubbles. It makes no network requests. The sidebar can display private conversation content.

Tested with Codex desktop. Browser navigation is unsupported. Very long chats, repeated questions, attachments and changes to the app's accessibility tree may affect matching. If a message is unloaded, scroll closer and try again.

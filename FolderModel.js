// FolderModel.js - App categorization logic

function categorizeApps(apps, folderConfig, appLibrary) {
  // Category mappings from freedesktop categories to our folders
  var categoryMap = {
    // Internet
    "Network": "INTERNET",
    "WebBrowser": "INTERNET",
    "Email": "INTERNET",
    "Chat": "SOCIAL",
    "InstantMessaging": "SOCIAL",
    "IRCClient": "SOCIAL",
    "Telephony": "SOCIAL",
    "VideoConference": "SOCIAL",

    // Office
    "Office": "OFFICE",
    "WordProcessor": "OFFICE",
    "Spreadsheet": "OFFICE",
    "Presentation": "OFFICE",
    "Calendar": "OFFICE",
    "ContactManagement": "OFFICE",
    "Database": "OFFICE",
    "Finance": "OFFICE",
    "ProjectManagement": "OFFICE",

    // Creative
    "Graphics": "CREATIVE",
    "Photography": "CREATIVE",
    "2DGraphics": "CREATIVE",
    "3DGraphics": "CREATIVE",
    "VectorGraphics": "CREATIVE",
    "RasterGraphics": "CREATIVE",
    "Publishing": "CREATIVE",
    "ImageEditor": "CREATIVE",

    // Media
    "AudioVideo": "MEDIA",
    "Audio": "MEDIA",
    "Video": "MEDIA",
    "Player": "MEDIA",
    "Recorder": "MEDIA",
    "Music": "MEDIA",

    // Games
    "Game": "GAMES",
    "ActionGame": "GAMES",
    "AdventureGame": "GAMES",
    "ArcadeGame": "GAMES",
    "BoardGame": "GAMES",
    "BlocksGame": "GAMES",
    "CardGame": "GAMES",
    "KidsGame": "GAMES",
    "LogicGame": "GAMES",
    "RolePlaying": "GAMES",
    "Shooter": "GAMES",
    "Simulation": "GAMES",
    "SportsGame": "GAMES",
    "StrategyGame": "GAMES",

    // Developer
    "Development": "DEVELOPER",
    "IDE": "DEVELOPER",
    "TextEditor": "DEVELOPER",
    "Debugger": "DEVELOPER",
    "WebDevelopment": "DEVELOPER",
    "GUIDesigner": "DEVELOPER",

    // System
    "System": "SYSTEM",
    "Settings": "SYSTEM",
    "Security": "SYSTEM",
    "Accessibility": "SYSTEM",
    "FileManager": "SYSTEM",
    "FileTools": "SYSTEM",
    "Monitor": "SYSTEM",
    "TerminalEmulator": "SYSTEM",
    "PackageManager": "SYSTEM",

    // Utilities
    "Utility": "UTILITIES",
    "Calculator": "UTILITIES",
    "Clock": "UTILITIES",
    "Archiving": "UTILITIES",
    "Compression": "UTILITIES",
    "FileTransfer": "UTILITIES",
    "TextTools": "UTILITIES"
  }

  // AI app detection by name patterns
  var aiPatterns = [
    /claude/i, /chatgpt/i, /openai/i, /copilot/i, /gemini/i,
    /llama/i, /ollama/i, /gpt/i, /anthropic/i, /hermes/i,
    /codex/i, /cursor/i, /tabnine/i, /codewhisperer/i,
    /midjourney/i, /stable.?diffusion/i, /dall-?e/i
  ]

  // Build folders with apps
  var folders = folderConfig.map(function(folder) {
    return {
      name: folder.name,
      icon: folder.icon,
      apps: folder.apps ? folder.apps.slice() : []
    }
  })

  var folderByName = {}
  folders.forEach(function(folder, i) {
    folderByName[folder.name] = i
  })

  // Categorize each app
  apps.forEach(function(app) {
    var categories = app.categories || []
    var name = appLibrary ? appLibrary.entryName(app) : (app.name || app.id)
    var assigned = false

    // Check for AI apps first
    for (var i = 0; i < aiPatterns.length; i++) {
      if (aiPatterns[i].test(name) || aiPatterns[i].test(app.id)) {
        if (folderByName["AI"] !== undefined) {
          folders[folderByName["AI"]].apps.push(app)
          assigned = true
          break
        }
      }
    }

    if (assigned) return

    // Check categories
    for (var j = 0; j < categories.length; j++) {
      var cat = categories[j]
      var targetFolder = categoryMap[cat]
      if (targetFolder && folderByName[targetFolder] !== undefined) {
        folders[folderByName[targetFolder]].apps.push(app)
        assigned = true
        break
      }
    }

    // Default unassigned apps to UTILITIES
    if (!assigned && folderByName["UTILITIES"] !== undefined) {
      folders[folderByName["UTILITIES"]].apps.push(app)
    }
  })

  return { folders: folders }
}

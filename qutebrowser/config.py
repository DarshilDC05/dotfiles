config.load_autoconfig()

c.scrolling.smooth = True
c.tabs.show = "always"
c.url.searchengines = {
    "DEFAULT": "https://www.google.com/search?q={}",
    "d": "https://duckduckgo.com/?q={}",
    "gh": "https://github.com/search?q={}",
}

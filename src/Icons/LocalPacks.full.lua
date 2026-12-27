-- Full build: packs are local and initialized on first use.
return {
    lucide = function() return require("./lucide/dist/Icons") end,
    solar = function() return require("./solar/dist/Icons") end,
    craft = function() return require("./craft/dist/Icons") end,
    geist = function() return require("./geist/dist/Icons") end,
    sfsymbols = function() return require("./sfsymbols/dist/Icons") end,
    gravity = function() return require("./gravity/dist/Icons") end,
}

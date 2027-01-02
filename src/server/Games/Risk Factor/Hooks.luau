local Game = require("../../Classes/Game")

--[=[
    This module hooks into the game and performs automatic actions when certain events occur.
    It is not an interface, it is scripted behavior.
    This separation servers to maintain a cleaner codebase. Eventually, other events might move here as well.
]=]

local Hooks = {}

--[=[
    Gets called when any player plays a trump card.
    The player argument represents the player who played the trump card.

]=]
function Hooks.OnTrumpPlayed(caller: Game.GameObject, player: Player | string, trump: any)
    
end

--[=[
    Gets called when a trump card is destroyed.
]=]
function Hooks.OnTrumpDestroyed(caller: Game.GameObject, trump: any)
    -- Notify all trump cards of the event
    for i, activeTrump in ipairs((caller :: any).activeTrumps) do
        if activeTrump.callbacks and activeTrump.callbacks.onDestroy then
            activeTrump.callbacks.onDestroy(caller, activeTrump, i)
        end
    end
end

--[=[
    Gets called when a round ends.
    impl
]=]
function Hooks.OnRoundEnd(caller: Game.GameObject)
    -- Notify all trump cards of the event
    for i, activeTrump in ipairs((caller :: any).activeTrumps) do
        if activeTrump.callbacks and activeTrump.callbacks.onRoundEnd then
            activeTrump.callbacks.onRoundEnd(caller, activeTrump, i)
        end
    end
end

--[=[
    Gets called when a player draws cards.
    The player argument represents the player who drew cards.
    impl
]=]
function Hooks.OnCardsDrawn(caller: Game.GameObject, player: Player | string, cards: { any })
    -- Notify all trump cards of the event
    for i, activeTrump in ipairs((caller :: any).activeTrumps) do
        if activeTrump.callbacks and activeTrump.callbacks.onDraw then
            activeTrump.callbacks.onDraw(caller, activeTrump, i)
        end
    end
end

--[=[
    Gets called when a player submits their cards.
    The player argument represents the player who submitted cards.
    impl
]=]
function Hooks.OnCardsSubmitted(caller: Game.GameObject, player: Player | string, cards: { any })
    -- Notify all trump cards of the event
    for i, activeTrump in ipairs((caller :: any).activeTrumps) do
        if activeTrump.callbacks and activeTrump.callbacks.onSubmit then
            activeTrump.callbacks.onSubmit(caller, activeTrump, i)
        end
    end
end

return Hooks

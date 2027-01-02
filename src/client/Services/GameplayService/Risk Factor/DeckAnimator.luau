local TweenService = game:GetService("TweenService")
local Static = workspace:WaitForChild("Static"):WaitForChild("Risk Factor")

local DeckAnimator = {}

const BASE_HEIGHT_52C = 0.172 -- 52 card height, studs
const DECK = Static:WaitForChild("Deck")

DeckAnimator.Cards = 52
DeckAnimator.Tween = nil

function DeckAnimator.SetCards(cards: number)
    DeckAnimator.Cards = cards
    if DeckAnimator.Tween then
        DeckAnimator.Tween:Pause()
        DeckAnimator.Tween:Destroy()
    end

    local newHeight = (BASE_HEIGHT_52C / (13*4)) * DeckAnimator.Cards
    DeckAnimator.Tween = TweenService:Create(DECK, TweenInfo.new(0.25, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out), { Size = Vector3.new(DECK.Size.X, newHeight, DECK.Size.Z) })
    DeckAnimator.Tween:Play()
end

return DeckAnimator

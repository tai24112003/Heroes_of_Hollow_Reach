--!strict
-- MonetizationService: MarketplaceService callbacks for passes and developer products (TDD §12)
-- Ownership is always verified server-side; never read from the player save.

local MarketplaceService = game:GetService("MarketplaceService")

local MonetizationService = {}

-- Idempotent receipt processor: grant the product before returning Granted
-- so a disconnect between grant and return cannot double-grant or silently drop (TDD §12).
MarketplaceService.ProcessReceipt = function(_receiptInfo: { [string]: any })
	-- TODO: dispatch by ProductId to the relevant grant handler
	return Enum.ProductPurchaseDecision.NotProcessedYet
end

return MonetizationService

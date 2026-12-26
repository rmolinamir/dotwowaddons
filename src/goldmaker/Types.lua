-- Domain contracts only. Monetary values are integer copper.
---@class GMListing
---@field itemLink? string
---@field quantity number
---@field buyoutAmount? number
---@field containsAccountItem? boolean
---@field containsOwnerItem? boolean
---@field auctionID? number

---@class GMSale
---@field day number UTC day of observation
---@field price number Gross sale before fees

---@class GMHistory
---@field asks table<number,number>
---@field sales table<string|number,GMSale>
---@field link? string

---@class GMMarket
---@field items table<string,GMHistory>
---@field day number
---@field house string
---@field serial? number
---@field lastManual? string
---@field lastID? string

---@class GMReference
---@field price? number
---@field rate? number Regional rate in basis points

---@class GMProviders
---@field search fun(mode:string):table?,string?
---@field lows fun(db:GMMarket,key:string,link:string):table<number,number>
---@field reference fun(id:string):GMReference
---@field vendor fun(link:string):number?

---@class GMOpportunity
---@field key string
---@field link string
---@field cost? number
---@field quantity? number
---@field value? number
---@field margin? number
---@field sales? number
---@field floor? number
---@field days? number
---@field external? boolean
---@field reference? GMReference
---@field discount number

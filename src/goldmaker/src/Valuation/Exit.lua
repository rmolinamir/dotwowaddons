local _, addon = ...

function addon.enoughPosts(sample)
    return sample and sample.total >= 5
end

-- Keep the fallback in copper, so a new competing price can be evaluated
-- from the two outcomes without starting from an already rounded result.
function addon.exitReturn(exit, proceeds)
    local expired = exit.total - exit.sold
    return math.floor((exit.sold * proceeds + expired * exit.fallback) / exit.total)
end

-- One 24h post, then sell to a merchant if it expires. The deposit comes
-- back on sale. Break-even includes its loss only on the expiry path.
function addon.exitEstimate(gross, vendor, sample)
    if not gross or not vendor or vendor <= 0 or not addon.enoughPosts(sample) then
        return
    end
    local exit = {
        sold = sample.sold,
        total = sample.total,
        deposit = sample.deposit,
        fallback = vendor - sample.deposit,
    }
    exit.breakEven = addon.exitReturn(exit, math.floor(gross * 95 / 100))
    return exit
end

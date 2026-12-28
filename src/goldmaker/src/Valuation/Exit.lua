local _, addon = ...

function addon.enoughPosts(sample)
    return sample and sample.total >= 5
end

-- One 24h post, then sell to a merchant if it expires. The deposit comes
-- back on sale. Break-even includes its loss only on the expiry path.
function addon.exitEstimate(gross, vendor, sample)
    if not gross or not vendor or vendor <= 0 or not addon.enoughPosts(sample) then
        return
    end
    local proceeds = math.floor(gross * 95 / 100)
    local expired = sample.total - sample.sold
    local fallback = vendor - sample.deposit
    return {
        sold = sample.sold,
        total = sample.total,
        deposit = sample.deposit,
        breakEven = math.floor((sample.sold * proceeds + expired * fallback) / sample.total),
    }
end

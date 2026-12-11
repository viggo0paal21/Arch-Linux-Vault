local accent = "{{colors.primary.default.hex_stripped}}"

-- the accent darkened to `brightness` (0.45 = 45 %), fully opaque
local function solid(brightness)
    local out = {}
    for i = 1, 5, 2 do
        out[#out + 1] = string.format("%02x", math.floor(tonumber(accent:sub(i, i + 1), 16) * brightness + 0.5))
    end
    return "rgba(" .. table.concat(out) .. "ff)"
end

return {
    border = "rgba({{colors.primary.default.hex_stripped}}ff)",
    border_dim = solid(0.45),   -- inactive borders: the accent at 45 % brightness, solid
    border_off = "rgba({{colors.primary.default.hex_stripped}}00)",
}
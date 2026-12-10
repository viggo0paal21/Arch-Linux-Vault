{% from "strength" import s, g %}{% set c = color7 | rgb | split(",") | map("int") | list %}{% set s = s if (c | max) - (c | min) > g else 0 -%}
return {
    border = "rgba({{color7 | saturate(s) | strip}}ff)",
    border_off = "rgba({{color7 | saturate(s) | strip}}00)",
}
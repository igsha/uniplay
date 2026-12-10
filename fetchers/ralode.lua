local logger = make_logger()

local function get_code(values, domain)
    if values.scode_begin then
        return values.scode_begin:sub(6)
    end

    local soup = lusoup.parse(values.scode)
    local src = soup:select_one("iframe"):attr("src")
    return domain .. src
end

return {
    fetch = function(params)
        logger:info("Download html %s", params.url)
        local res = retry(lureq.get, params.url)
        local soup = lusoup.parse(res.body)
        local scripts = soup:select("script")
        local players = fun.iter(scripts):map(function(script)
            local text = script:text()
            local json_text = text:match("RalodePlayer%.init%((%b{})")
            if json_text ~= nil then
                return json.decode(json_text)
            end
        end):filter(function(x) return x ~= nil end):nth(1)

        local domain = params.url:match("^[^/]+://[^/]+")
        return {
            list = fun.iter(players):map(function(_, v)
                return {
                    title = v.name,
                    hashkey = "url",
                    fetcher = "selector",
                    type = "selectable",
                    list = fun.iter(v.items):map(function(_, val)
                        return {
                            url = get_code(val, domain),
                            title = val.sname,
                            referer = params.referer,
                            ksort = tonumber(val.lssort),
                        }
                    end):sort(function(a, b)
                        return a.ksort > b.ksort
                    end):map(function(x)
                        x.ksort = nil
                        return x
                    end):totable(),
                }
            end):totable(),
            title = logger.current_name,
            hashkey = "title",
            fetcher = "selector",
            type = "selectable",
        }
    end,
}

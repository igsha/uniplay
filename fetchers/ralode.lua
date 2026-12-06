local logger = make_logger()

return {
    fetch = function(params)
        logger:info("Download html %s", params.url)
        local res, err = lureq.get(params.url)
        assert(res and res.ok, err)

        local soup = lusoup.parse(res.text)
        local scripts = soup:select("script")
        local players do
            for _, script in ipairs(scripts) do
                local text = script:text()
                local json_text = text:match("RalodePlayer%.init%((%b{})")
                if json_text then
                    players = json.decode(json_text)
                    break
                end
            end
        end

        return {
            list = fun.iter(players):map(function(_, v)
                return {
                    title = v.name,
                    hashkey = "url",
                    fetcher = "selector",
                    type = "selectable",
                    list = fun.iter(v.items):map(function(_, val)
                        return {
                            url = val.scode_begin:sub(6),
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

local logger = make_logger()

return {
    fetch = function(params)
        logger:info("Download %s [referer:%s]", params.url, params.referer)
        local res, err = lureq.get(params.url, {
            headers = {
                referer = params.referer,
            }
        })
        assert(res and res.ok, err)

        local soup = lusoup.parse(res.text)
        local scripts = soup:select("script")
        local config = fun.iter(scripts):map(function(script)
            local text = script:text()
            local config_text = text:match("var config%s*=%s*(%b{})")
            if config_text then
                return json.decode(config_text)
            end
        end):filter(function(x) return x ~= nil end):nth(1)

        assert(config ~= nil, ("No config json in %s"):format(table.concat(fun.iter(scripts)
            :map(function(x) return (x:text()) end):totable(),
        "\n")))

        local src = fun.iter(config.sources):reduce(function(acc, val)
            logger:info("Video label=%s src=%s type=%s", val.label, val.src, val.type)
            return acc == nil and ("https:" .. val.src) or acc
        end, nil)
        local target_lang = config.subtitleAuto or "en"
        local subs = fun.iter(config.subtitles or {}):filter(function(val)
            logger:info("Subs label=%s src=%s type=%s lang=%s", val.label, val.src, val.type, val.lang)
            return val.lang == target_lang
        end):reduce(function(acc, val) return acc == nil and ("https:" .. val.src) or acc end, nil)

        return {
            url = src,
            subsurl = subs,
            title = title,
            type = "video",
            fetcher = "mpv",
        }
    end,
}

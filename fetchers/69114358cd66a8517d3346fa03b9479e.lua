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
        local config do
            for _, script in ipairs(scripts) do
                local text = script:text()
                local config_text = text:match("var config%s*=%s*(%b{})")
                if config_text then
                    config = json.decode(config_text)
                    break
                end
            end
        end

        assert(config ~= nil, ("No config json in %s"):format(table.concat(fun.iter(scripts)
            :map(function(x) return (x:text()) end):totable(),
        "\n")))

        local src = fun.iter(config.sources):map(function(val)
            logger:info("Video label=%s src=%s type=%s", val.label, val.src, val.type)
        end):head()
        local subs = fun.iter(config.subtitles or {}):filter(function(val)
            logger:info("Subs label=%s src=%s type=%s lang=%s", val.label, val.src, val.type, val.lang)
            return val.lang == (config.subtitleAuto or "en")
        end):take(1):map(function(val) return "https:" .. val.src end):totable()

        return {
            url = "https:" .. src,
            subsurl = #subs ~= 0 and subs[1] or nil,
            title = title,
            type = "video",
            fetcher = "mpv",
        }
    end,
}

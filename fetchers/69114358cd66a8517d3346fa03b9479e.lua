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

        for _, val in pairs(config.sources) do
            logger:info("Video label=%s src=%s type=%s", val.label, val.src, val.type)
        end
        for _, val in pairs(config.subtitles) do
            logger:info("Subs label=%s src=%s type=%s lang=%s", val.label, val.src, val.type, val.lang)
        end

        return {
            url = "https:" .. config.sources[1].src,
            subsurl = config.subtitles and ("https:" .. config.subtitles[1].src) or nil,
            title = title,
            type = "video",
            fetcher = "mpv",
        }
    end,
}

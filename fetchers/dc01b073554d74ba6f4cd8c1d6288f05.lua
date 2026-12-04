local logger = make_logger()

return {
    fetch = function(params)
        local res, err = lureq.get(params.url)
        assert(res and res.ok, err)

        local soup = lusoup.parse(res.text)
        local links = soup:select("script[type='application/ld+json']")
        local title = nil
        local url = nil
        for _, link in ipairs(links) do
            local text = select(1, link:text())
            local val = json.decode(text)
            if val["@type"] == "VideoObject" then
                title = val.name
                url = val.embedUrl
                break
            end
        end

        local domain = params.url:match("[^/]+://[^/]+")
        logger:info("Download url %s [referer:%s]", url, domain)
        res, err = lureq.get(url, {
            headers = {
                referer = domain,
            }
        })
        assert(res and res.ok, err)

        local soup = lusoup.parse(res.text)
        local scripts = soup:select("script")
        local config = nil
        for _, script in ipairs(scripts) do
            local text = select(1, script:text())
            local config_text = text:match("var config%s*=%s*(%b{})")
            if config_text then
                config = json.decode(config_text)
                break
            end
        end

        assert(config ~= nil, ("No config json in %s"):format(table.concat(
            fun.iter(scripts)
                :map(function(x) return (x:text()) end)
                :totable(),
        "\n")))
        fun.iter(config.sources):each(function(source)
            logger:info("label=%s src=%s type=%s", source.label, source.src, source.type)
        end)

        return {
            url = "https:" .. config.sources[1].src,
            title = title,
            type = "video",
        }
    end,
}

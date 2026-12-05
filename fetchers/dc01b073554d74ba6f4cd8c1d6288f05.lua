local logger = make_logger()

local function handle_movie(params, content)
    logger:info("Extract video")
    local soup = lusoup.parse(content)
    local links = soup:select("script[type='application/ld+json']")
    local title, url
    for _, link in ipairs(links) do
        local val = json.decode((link:text()))
        if val["@type"] == "VideoObject" then
            url, title = val.embedUrl, val.name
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

    for _, source in ipairs(config.sources) do
        logger:info("label=%s src=%s type=%s", source.label, source.src, source.type)
    end

    return {
        url = "https:" .. config.sources[1].src,
        title = title,
        type = "video",
    }
end

local function handle_list(content)
    logger:info("List videos")
    local soup = lusoup.parse(content)
    local dle_content = soup:select_one("#dle-content")
    local pnext = dle_content:select_one("span.pnext a"):attr("href")
    logger:debug("Next url %s", pnext)

    local series = fun.iter(dle_content:select(".kino-title a")):map(function(seria)
        local title = seria:attr("title")
        if title == nil or title == "" then
            title = seria:select_one("h2"):text()
        end

        return {
            url = seria:attr("href"),
            title = title,
        }
    end):chain(pnext ~= nil and {{
            url = pnext,
            title = "###next###",
        }} or {}
    ):totable()

    return {
        list = series,
        hashkey = "url",
        type = "selectable",
        title = logger.current_name,
    }
end

return {
    fetch = function(params)
        logger:info("Download html %s", params.url)
        local res, err = lureq.get(params.url)
        assert(res and res.ok, err)
        if params.url:match("/tags/") then
            return handle_list(res.text)
        else
            return handle_movie(params, res.text)
        end
    end,
}

local logger = make_logger()

local function handle_movie(params)
    logger:info("Redirect fetcher")
    return {
        url = params.url,
        referer = params.url:match("[^/]+://[^/]+"),
        fetcher = "ralode",
    }
end

local function handle_list(params)
    logger:info("List videos %s", params.url)
    local res, err = lureq.get(params.url)
    assert(res and res.ok, err)

    local soup = lusoup.parse(res.text)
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
        if params.url:match("/tags/") then
            return handle_list(params)
        else
            return handle_movie(params)
        end
    end,
}

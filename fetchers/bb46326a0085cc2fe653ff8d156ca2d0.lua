local logger = make_logger()

return {
    fetch = function(params)
        logger:info("Download %s", params.url)
        local res, err = lureq.get(params.url)
        assert(res and res.ok, err)

        local soup = lusoup.parse(res.text)
        local url = fun.iter(soup:select("video source")):map(function(val)
            local src = val:attr("src")
            logger:debug("Extract src %s", src)
            return src
        end):head()

        dbg(url ~= nil)
        return {
            url = url,
            title = params.title,
            type = "video",
            fetcher = "mpv",
        }
    end,
}

local logger = make_logger()

return {
    fetch = function(params)
        assert(params.url:match("/video/[0-9]+"), ("Unsupported url %s"):format(params.url))

        logger:info("Download %s", params.url)
        local res, err = lureq.get(params.url)
        assert(res and res.ok, err)

        local soup = lusoup.parse(res.text)
        local title = soup:select_one("title"):text()
        local links = soup:select("div[id^='download_wrap_25_'] a.link.grey")
        local result = fun.iter(links):reduce(function(acc, link)
            local url = link:attr("href")
            local url_desc = link:select_one("span.m span"):text()
            logger:info("video: [%s] [%s]", url_desc, url)
            return acc ~= nil and acc or {
                url = url,
                title = title,
                type = "video",
                fetcher = "mpv",
            }
        end, nil)

        return result
    end,
}

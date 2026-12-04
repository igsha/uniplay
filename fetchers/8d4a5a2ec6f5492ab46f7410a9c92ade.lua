local logger = make_logger()

return {
    fetch = function(params)
        assert(params.url:match("/video/[0-9]+"), ("Unsupported url %s"):format(params.url))

        local res, err = lureq.get(params.url)
        assert(res and res.ok, err)

        local soup = lusoup.parse(res.text)
        local links = soup:select("div[id^='download_wrap_25_'] a.link.grey")
        local result = nil
        for i, link in ipairs(links) do
            local url = link:attr("href")
            local title = link:select_one("span.m span"):text()
            logger:info("video: [%s] [%s]", title, url)
            if i == 1 then
                result = {
                    url = url,
                    title = title,
                    type = "video",
                }
            end
        end

        return result
    end,
}

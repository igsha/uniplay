local logger = make_logger()

return {
    fetch = function(params)
        logger:info("Download %s [referer:%s]", params.url, params.referer)
        local res = retry(lureq.get, params.url, {
            headers = {
                referer = params.referer,
            }
        })

        local soup = lusoup.parse(res.text)
        local url = soup:select_one("iframe"):attr("src")
        if url:match("^//") then
            url = "https:" .. url
        end

        logger:info("Extract %s", url)
        return {
            url = url,
            title = params.title,
        }
    end,
}

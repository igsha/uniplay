local logger = make_logger()

return {
    fetch = function(params)
        if params.url:match("/video.php%?id=%d+") then
            logger:info("Redirect %s to fetcher [iframe]", params.url)
            return {
                url = params.url,
                title = params.title,
                fetcher = "iframe",
            }
        else
            logger:info("Redirect %s to [ralode]", params.url)
            return {
                url = params.url,
                title = params.title,
                fetcher = "ralode",
            }
        end
    end,
}

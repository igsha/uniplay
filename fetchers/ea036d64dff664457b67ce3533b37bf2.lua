local logger = make_logger()

return {
    fetch = function(params)
        if params.url:match("/video.php%?id=%d+") then
            logger:info("Redirect %s to fetcher [iframe]", params.url)
            return {
                url = params.url,
                title = params.title,
                fetchers = {"iframe", "auto", "mpv"}
            }
        else
            logger:info("Redirect %s to [ralode]", params.url)
            return {
                url = params.url,
                title = params.title,
                fetchers = {"ralode", logger.current_name},
            }
        end
    end,
}

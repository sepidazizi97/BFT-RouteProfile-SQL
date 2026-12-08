SELECT
    x.SeasonYear AS "Season Year",
    x.SeasonNumber AS "Season Number",
    x.Season AS "Season",
    x.RouteShortName AS "Route Short Name",

    MAX(x.RouteName) AS "Route Name",

    ROUND(
        SUM(x.DailyRevenueMiles),
        2
    ) AS "TotalSeasonalRevenueMiles",

    ROUND(
        AVG(
            CASE
                WHEN x.DayType = 'Weekday'
                THEN x.DailyRevenueMiles
            END
        ),
        2
    ) AS "AverageDailyRevenueMilesWeekday",

    ROUND(
        AVG(
            CASE
                WHEN x.DayType = 'Saturday'
                THEN x.DailyRevenueMiles
            END
        ),
        2
    ) AS "AverageDailyRevenueMilesSaturday",

    ROUND(
        AVG(
            CASE
                WHEN x.DayType = 'Sunday'
                THEN x.DailyRevenueMiles
            END
        ),
        2
    ) AS "AverageDailyRevenueMilesSunday"

FROM (

    SELECT
        t.ServiceDate,
        t.SeasonYear,
        t.SeasonNumber,
        t.Season,
        t.DayType,
        t.RouteShortName,

        MAX(t.RouteName) AS RouteName,

        SUM(t.TripRevenueMiles)
            AS DailyRevenueMiles

    FROM (

        SELECT
            CAST(dd.FullDate AS DATE)
                AS ServiceDate,

            ------------------------------------------------
            -- SEASON YEAR
            ------------------------------------------------

            CASE
                WHEN dd.Month = 12
                THEN dd.Year + 1
                ELSE dd.Year
            END AS SeasonYear,

            ------------------------------------------------
            -- SEASON NUMBER
            ------------------------------------------------

            CASE
                WHEN dd.Month IN (12,1,2) THEN 1
                WHEN dd.Month IN (3,4,5) THEN 2
                WHEN dd.Month IN (6,7,8) THEN 3
                WHEN dd.Month IN (9,10,11) THEN 4
            END AS SeasonNumber,

            ------------------------------------------------
            -- SEASON NAME
            ------------------------------------------------

            CASE
                WHEN dd.Month IN (12,1,2)
                    THEN 'Winter'
                WHEN dd.Month IN (3,4,5)
                    THEN 'Spring'
                WHEN dd.Month IN (6,7,8)
                    THEN 'Summer'
                WHEN dd.Month IN (9,10,11)
                    THEN 'Fall'
            END AS Season,

            ------------------------------------------------
            -- SERVICE DAY CATEGORY
            ------------------------------------------------

            CASE
                WHEN dd.DayName IN (
                    'Monday',
                    'Tuesday',
                    'Wednesday',
                    'Thursday',
                    'Friday'
                )
                THEN 'Weekday'

                WHEN dd.DayName = 'Saturday'
                THEN 'Saturday'

                WHEN dd.DayName = 'Sunday'
                THEN 'Sunday'
            END AS DayType,

            r.RouteShortName AS RouteShortName,

            MAX(r.RouteName) AS RouteName,

            wi.WorkItemKey,

            ------------------------------------------------
            -- REVENUE MILES PER WORK ITEM
            ------------------------------------------------

            AVG(
                CAST(
                    wic.OdometerEnd - wic.OdometerStart
                    AS DECIMAL(18,4)
                )
            ) AS TripRevenueMiles

        FROM DateDimension dd

        ----------------------------------------------------
        -- REPORTING PERIOD CONFIGURATION
        -- CHANGE THE TWO DATES BELOW AS NEEDED
        -- START DATE: INCLUSIVE
        -- END DATE: EXCLUSIVE
        ----------------------------------------------------

        CROSS JOIN (
            SELECT
                CAST('2025-12-01' AS DATETIME)
                    AS StartDate,

                CAST('2026-12-01' AS DATETIME)
                    AS EndDate
        ) config

        ----------------------------------------------------
        -- TABLE JOINS
        ----------------------------------------------------

        INNER JOIN sch_WorkItem wi
            ON wi.ScheduledDateKey =
               dd.DateDimensionKey

        INNER JOIN sch_WorkItemCompleted wic
            ON wic.WorkItemKey =
               wi.WorkItemKey

        INNER JOIN sch_Route r
            ON r.RouteKey =
               wi.RouteKey

        INNER JOIN BlockItemType blit
            ON blit.BlockItemTypeKey =
               wi.BlockItemTypeKey

        ----------------------------------------------------
        -- FILTERS
        ----------------------------------------------------

        WHERE
            dd.FullDate >= config.StartDate

            AND dd.FullDate < config.EndDate

            AND blit.BlockItemTypeCode = 2

            AND r.RouteShortName IN (
                '1','10','123','123s','170',
                '2','2x','20','225','240','240x','25',
                '26','26s','27','27x','3','40',
                '41','42','47','48','50',
                '60','61','64','64x','65','66','67','68'
            )

            AND wic.OdometerEnd > wic.OdometerStart

        ----------------------------------------------------
        -- WORK ITEM LEVEL AGGREGATION
        ----------------------------------------------------

        GROUP BY
            dd.FullDate,
            dd.Year,
            dd.Month,
            dd.DayName,
            r.RouteShortName,
            wi.WorkItemKey

    ) t

    --------------------------------------------------------
    -- DAILY ROUTE LEVEL AGGREGATION
    --------------------------------------------------------

    GROUP BY
        t.ServiceDate,
        t.SeasonYear,
        t.SeasonNumber,
        t.Season,
        t.DayType,
        t.RouteShortName

) x

------------------------------------------------------------
-- SEASONAL ROUTE LEVEL AGGREGATION
------------------------------------------------------------

GROUP BY
    x.SeasonYear,
    x.SeasonNumber,
    x.Season,
    x.RouteShortName

-- Baseball Ops Analytics: Talent Pipeline & Salaray Dynamics

-- PART I: SCHOOL ANALYSIS
-- Talent Pipeline: Which Schools Fuel MLB Rosters?

-- 2. How has our sourcing pool evolved? In each decade, how many unique schools contribued players?
SELECT FLOOR(yearID/10) * 10 decade, 
		COUNT(DISTINCT sd.schoolID) number_of_players
FROM players p
JOIN schools s 
	ON p.playerID = s.playerID
JOIN school_details sd
	ON s.schoolID = sd.schoolID
GROUP BY decade
ORDER BY decade ASC;

-- 3. What are the top 5 schools that produced the most players?
SELECT sd.name_full School_Name, COUNT(s.schoolID) number_of_players
FROM players p
JOIN schools s 
	ON p.playerID = s.playerID
JOIN school_details sd
	ON s.schoolID = sd.schoolID
GROUP BY s.schoolID
ORDER BY number_of_players DESC
LIMIT 5;


-- 4. Who were the top school partners each decade?
SELECT
	decade,
    School_Name,
    number_of_players
FROM (
SELECT
 FLOOR(yearID/10) * 10 decade, 
        sd.name_full School_Name,
        COUNT(DISTINCT p.playerID) number_of_players,
        RANK() OVER (PARTITION BY FLOOR(s.yearID/10) * 10 ORDER BY COUNT(DISTINCT p.playerID) DESC
        ) AS rank_in_decade
FROM players p
JOIN schools s 
	ON p.playerID = s.playerID
JOIN school_details sd
	ON s.schoolID = sd.schoolID
GROUP BY decade, School_Name) ranked_schools
WHERE rank_in_decade <=3
ORDER BY decade, rank_in_decade;



-- PART II: SALARY ANALYSIS
-- Comp Strategy: Where Does Team Spend Concentrate?

-- 2. The top 20% of teams in terms of average annual spending

WITH ts AS (
	SELECT teamID, yearID, SUM(salary) AS total_spend
	FROM player_salaries
	GROUP BY teamID, yearID
	ORDER BY teamID, yearID),

sp AS (
	SELECT teamID, AVG(total_spend) AS avg_spend, 
		NTILE(5) OVER(ORDER BY AVG(total_spend) DESC) AS spend_pct
	FROM ts
	GROUP BY teamID)

SELECT teamID, ROUND(avg_spend / 1000000, 1) AS avg_spend_millions
FROM sp 
WHERE spend_pct = 1;

-- average annual spending = total salary/ years

-- 3. For each team, show the cumulative sum of spending over the years
WITH ts AS (
SELECT teamID, yearID, SUM(salary) AS total_spend
FROM player_salaries
GROUP BY teamID, yearID
ORDER BY teamID, yearID)

SELECT teamID, yearID, 
	ROUND(SUM(total_spend) OVER (PARTITION BY teamID ORDER BY yearID) / 1000000, 1) AS cumulative_sum_millions 
FROM ts;


-- 4. The first year that each team's cumulative spending surpassed 1 billion
WITH ts AS (
SELECT teamID, yearID, SUM(salary) AS total_spend
FROM player_salaries
GROUP BY teamID, yearID
ORDER BY teamID, yearID),

cs AS (
SELECT teamID, yearID, 
	SUM(total_spend) OVER (PARTITION BY teamID ORDER BY yearID) AS cumulative_sum
FROM ts),

fy AS (
SELECT teamID, yearID, cumulative_sum, ROW_NUMBER() OVER(PARTITION BY teamID ORDER BY yearID) AS first_year
FROM cs
WHERE cumulative_sum > 1000000000)

SELECT teamID, yearID, cumulative_sum
FROM fy
WHERE first_year = 1;



-- PART III: PLAYER CAREER ANALYSIS
-- Workforce Analytics: Careers, Longevity & Mobillity

-- 1. View the players table and find the number of players in the table
SELECT playerID, COUNT(DISTINCT playerID) AS players
FROM players
GROUP BY playerID;
SELECT COUNT(playerID) AS players
FROM players;


-- 2. For each player, calculate their age at their first game, their last game, and their career length 
-- Sorting from longest career to shortest career.

SELECT nameGiven,
    TIMESTAMPDIFF(YEAR, CAST(CONCAT(birthYear, '-', birthMonth, '-', birthDay) AS DATE), debut) AS starting_age,
    TIMESTAMPDIFF(YEAR, CAST(CONCAT(birthYear, '-', birthMonth, '-', birthDay) AS DATE), finalGame) AS retiring_age,
    TIMESTAMPDIFF(YEAR, debut, finalGame) AS career_length
FROM players
ORDER BY career_length DESC;


-- 3. What team did each player play on for their starting and ending years?

SELECT p.nameGiven, ps.yearID As starting_year, ps.teamID As starting_team,
 e.yearID As final_year, e.teamID As final_team
FROM players AS p
JOIN player_salaries AS ps
	ON p.playerID = ps.playerID
    AND YEAR(p.debut) = ps.yearID
    JOIN player_salaries AS e
	ON p.playerID = e.playerID
    AND YEAR(p.finalGame) = e.yearID
    ;
    
    

-- 4. How many players started and ended on the same team and also played for over a decade?

SELECT p.nameGiven, ps.yearID As starting_year, ps.teamID As starting_team,
 e.yearID As final_year, e.teamID As final_team
FROM players AS p
JOIN player_salaries AS ps
	ON p.playerID = ps.playerID
    AND YEAR(p.debut) = ps.yearID
    JOIN player_salaries AS e
	ON p.playerID = e.playerID
    AND YEAR(p.finalGame) = e.yearID
WHERE ps.teamID = e.teamID AND e.yearID - ps.yearID > 10;
    
    

-- PART IV: PLAYER COMPARISON ANALYSIS
    
-- 2. Which players have the same birthday?
WITH bn AS (
SELECT CAST(CONCAT(birthYear, '-', birthMonth, '-', birthDay) AS DATE) AS birth_date, nameGiven
FROM players)

SELECT birth_date, GROUP_CONCAT(nameGiven SEPARATOR ', ') AS players
FROM bn
WHERE YEAR(birth_date) BETWEEN 1980 AND 1990
GROUP BY birth_date
ORDER BY birth_date;
    

-- 3. Create a summary table that shows for each team, what percent of players bat right, left and both

WITH pp AS (
SELECT p.playerID, p.nameGiven, p.bats, ps.teamID, 
	ROUND(SUM(CASE WHEN bats = 'B' THEN 1 ELSE 0 END) / COUNT(ps.playerID)* 100, 1) AS bats_both,
    ROUND(SUM(CASE WHEN bats = 'L' THEN 1 ELSE 0 END) / COUNT(ps.playerID)* 100, 1) AS bats_left,
    ROUND(SUM(CASE WHEN bats = 'R' THEN 1 ELSE 0 END) / COUNT(ps.playerID)* 100, 1) AS bats_right    
FROM players AS p
JOIN player_salaries AS ps
ON p.playerID = ps.playerID
GROUP BY ps.teamID
ORDER BY ps.teamID, p.bats)

SELECT teamID, bats_both, bats_left, bats_right
FROM pp;

SELECT nameGiven, bats
FROM players;

-- 4. How have average height and weight at debut game changed over the years, and what's the decade-over-decade difference?
SELECT AVG(height) as avg_height, AVG(weight) AS avg_weight, YEAR(debut) as debut_year
FROM players
WHERE YEAR(debut) BETWEEN 1920 AND 2010
GROUP BY YEAR(debut)
ORDER BY YEAR(debut)
;

WITH hw AS (
SELECT ROUND(AVG(height), 1) as avg_height, ROUND(AVG(weight), 1) AS avg_weight, FLOOR(YEAR(debut)/10) * 10 as debut_year
FROM players
WHERE YEAR(debut) BETWEEN 1900 AND 2010
GROUP BY debut_year
ORDER BY debut_year)

SELECT debut_year, 
avg_height - LAG(avg_height) OVER(ORDER BY debut_year) AS prior_height,
avg_weight - LAG(avg_weight) OVER(ORDER BY debut_year) AS prior_weight
FROM hw
WHERE debut_year IS NOT NULL
;









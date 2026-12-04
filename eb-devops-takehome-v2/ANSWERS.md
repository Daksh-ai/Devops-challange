# Part 5 — Written question

## Q1. Moving from ingress-nginx to Kubernetes Gateway API

I would move the 40 Ingress rules one by one, not all at once. First, I would make a list of the current rules. I would check which websites they serve, which paths they use, and how HTTPS is set up. I would also note any special settings.

Next, I would set up the new Gateway API controller. I would test it with one or two routes first. I would check that each route reaches the correct app and that HTTPS works.

When the test is successful, I would add the new routes while keeping the old Ingress rules running. I would test the new routes before sending real users to them. Then I would move a small amount of traffic to the new gateway and check that the apps are working properly. If there are no problems, I would move more traffic step by step.

I would keep the old setup ready until the new gateway is working for all 40 routes. If something goes wrong, I can send traffic back to the old setup. I would remove the old setup only after everything has been tested.

Some things may need changes during the move. For example, website paths, redirects, HTTPS certificates, login settings and time limits may work differently. I would test these carefully. Moving in small steps makes it easier to find problems and helps keep the platform available.

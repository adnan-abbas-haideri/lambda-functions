## What the function does

When invoked, the Lambda function:

1.  Lists EC2 instances in the `running` state and prints their instance
    IDs.
2.  Lists EBS volumes in the current Region and prints each volume's ID,
    state, and attachment information.
3.  Lists EBS snapshots owned by the AWS account and prints the total
    count.
4.  Checks the volume associated with each snapshot.
5.  If AWS returns `InvalidVolume.NotFound` for that volume, deletes the
    associated snapshot.
6.  Prints progress and results to CloudWatch Logs.

The function also prints a message if a snapshot has no `VolumeId` in
the response and attempts to delete that snapshot.

## Requirements

-   An AWS Lambda function using Python.
-   An execution role for the Lambda function.
-   Permission to call the required EC2 APIs.
-   CloudWatch Logs permissions so Lambda can write execution logs.

The code uses `boto3`, which is included in the standard AWS Lambda
Python runtime.

## Required IAM permissions

Attach an IAM policy to the Lambda execution role that allows these
actions:

  -----------------------------------------------------------------------
  IAM action                          Why it is needed
  ----------------------------------- -----------------------------------
  `ec2:DescribeInstances`             List running EC2 instances

  `ec2:DescribeVolumes`               List volumes and check a snapshot's
                                      source volume

  `ec2:DescribeSnapshots`             List snapshots owned by the account

  `ec2:DeleteSnapshot`                Delete a snapshot when the code's
                                      deletion condition is met

  `logs:CreateLogGroup`               Allow creation of the log group

  `logs:CreateLogStream`              Allow creation of log streams

  `logs:PutLogEvents`                 Write log output to CloudWatch
  -----------------------------------------------------------------------

